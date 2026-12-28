import 'dart:async';

import '../../../core/domain/cancel_token.dart';
import '../../../core/domain/new_id.dart';
import '../../../core/errors/result.dart';
import '../../ai_providers/domain/ai_accounts.dart';
import '../../ai_providers/domain/ai_provider_config.dart';
import '../../ai_providers/domain/context_window.dart';
import '../../ai_providers/domain/generation.dart';
import '../../ai_providers/domain/llm_model.dart';
import '../../ai_providers/domain/llm_provider.dart';
import '../../ai_providers/domain/tool_aliases.dart';
import '../../permissions/domain/action_log.dart';
import '../../permissions/domain/tool_approval.dart';
import '../../permissions/domain/tool_executor.dart';
import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/server_manager.dart';
import '../../servers/domain/server_session.dart';
import 'conversation.dart';
import 'llm_history.dart';
import 'message.dart';
import 'untrusted.dart';

enum TurnPhase {
  /// Rien en cours.
  idle,

  /// Demande envoyée, rien reçu.
  waiting,
  generating,
  awaitingConfirmation,
  runningTool,
  done,
  interrupted,
  failed,
}

/// Où en est la réponse au dernier message d'une conversation.
class Turn {
  const Turn(
    this.phase, {
    this.live,
    this.approval,
    this.failure,
    this.retryIn,
    this.preparing,
  });

  static const idle = Turn(TurnPhase.idle);

  final TurnPhase phase;

  /// Message en cours, plus récent que celui de la base.
  final Message? live;

  /// Présente seulement en [TurnPhase.awaitingConfirmation].
  final ToolApproval? approval;
  final AppFailure? failure;

  /// Échec passager : nouvel essai après ce délai.
  final Duration? retryIn;

  /// Outil dont le modèle écrit les paramètres.
  final String? preparing;

  bool get isRunning => switch (phase) {
    TurnPhase.waiting ||
    TurnPhase.generating ||
    TurnPhase.awaitingConfirmation ||
    TurnPhase.runningTool => true,
    _ => false,
  };
}

/// Conduit chaque conversation : message → modèle → outils → modèle → réponse.
///
/// Chaque étape est enregistrée avant de passer à la suivante. Les outils
/// passent tous par [ToolExecutor], un par un.
class ChatEngine {
  ChatEngine({
    required this._conversations,
    required this._messages,
    required this._aiProviders,
    required this._provider,
    required this._servers,
    required this._executor,
    this._now = DateTime.now,
    this.maxSteps = 25,
    this.maxDuration = const Duration(minutes: 15),
  });

  /// Attente au plus d'un serveur en cours de connexion.
  static const _connectionWait = Duration(seconds: 8);
  static const _displayInterval = Duration(milliseconds: 60);
  static const _saveInterval = Duration(seconds: 1);

  final ConversationRepository _conversations;
  final MessageRepository _messages;
  final AiProviderRepository _aiProviders;
  final LlmProvider Function(AiProviderType type) _provider;
  final ServerManager _servers;
  final ToolExecutor _executor;
  final DateTime Function() _now;

  /// Réponses du modèle au plus pour un message.
  final int maxSteps;

  /// Durée au plus d'un tour, sans compter l'attente des confirmations.
  final Duration maxDuration;

  final Map<String, _Run> _runs = {};
  final Map<String, Turn> _turns = {};
  final Map<(String, String), ContextWindow> _windows = {};
  final _changes = StreamController<String>.broadcast(sync: true);
  DateTime _last = DateTime.fromMicrosecondsSinceEpoch(0, isUtc: true);

  Turn turn(String conversationId) => _turns[conversationId] ?? Turn.idle;

  Stream<Turn> watch(String conversationId) => Stream.multi((listener) {
    listener.add(turn(conversationId));
    final changes = _changes.stream
        .where((id) => id == conversationId)
        .listen((_) => listener.add(turn(conversationId)));
    listener.onCancel = changes.cancel;
  });

  /// Rend la main dès que le message est enregistré ; la réponse suit. Échoue
  /// avec [Cancelled] si une réponse est déjà en cours.
  Future<Result<void>> send(String conversationId, String text) async {
    if (_runs.containsKey(conversationId)) return const Err(Cancelled());
    final run = _begin(conversationId);
    final saved = await _saveUserMessage(conversationId, text);
    if (saved case Err(:final failure)) {
      _end(run, Turn(TurnPhase.failed, failure: failure));
      return saved;
    }
    unawaited(_drive(run));
    return saved;
  }

  /// Relance la réponse au dernier message, ou continue un tour arrêté. Les
  /// outils déjà exécutés ne le sont pas à nouveau.
  Future<void> retry(String conversationId) async {
    if (_runs.containsKey(conversationId)) return;
    final run = _begin(conversationId);
    if (await _messages.readConversation(conversationId) case Ok(:final value)
        when value.isNotEmpty) {
      final last = value.last;
      if (last.role == MessageRole.assistant && last.toolCalls.isEmpty) {
        await _messages.delete(last.id);
      }
    }
    unawaited(_drive(run));
  }

  /// Coupe tout de suite. Le texte reçu est gardé, aucun outil ne part ensuite.
  void stop(String conversationId) => _runs[conversationId]?.cancel.cancel();

  /// Arrête et attend que tout soit enregistré, avant une suppression.
  Future<void> close(String conversationId) async {
    final run = _runs[conversationId];
    run?.cancel.cancel();
    await run?.finished.future;
    _turns.remove(conversationId);
    _windows.removeWhere((key, _) => key.$1 == conversationId);
  }

  /// Oublie l'issue du dernier tour, par exemple après une suppression.
  void forget(String conversationId) {
    if (_runs.containsKey(conversationId)) return;
    _turns.remove(conversationId);
    if (!_changes.isClosed) _changes.add(conversationId);
  }

  /// L'app passe en arrière-plan, et peut être arrêtée sans prévenir.
  Future<void> flush() async {
    for (final run in [..._runs.values]) {
      if (run.draft case final draft?) await _messages.save(draft);
    }
  }

  void dispose() {
    for (final run in _runs.values) {
      run.cancel.cancel();
    }
    unawaited(_changes.close());
  }

  // Déroulement

  _Run _begin(String conversationId) {
    final run = _runs[conversationId] = _Run(conversationId, maxDuration, _now);
    _show(run, const Turn(TurnPhase.waiting));
    return run;
  }

  void _show(_Run run, Turn turn) {
    _turns[run.id] = turn;
    if (!_changes.isClosed) _changes.add(run.id);
  }

  void _end(_Run run, Turn turn) {
    run.pauseClock();
    _runs.remove(run.id);
    _show(run, Turn(turn.phase, failure: turn.failure, live: run.draft));
    run.finished.complete();
  }

  Future<void> _drive(_Run run) async {
    Turn end;
    run.resumeClock();
    try {
      end = await _loop(run);
    } catch (error) {
      end = Turn(
        TurnPhase.failed,
        failure: error is AppFailure
            ? error
            : UnknownFailure('${error.runtimeType}'),
      );
    }
    await _conversations.update(
      run.id,
      (conversation) => conversation.copyWith(updatedAt: _now().toUtc()),
    );
    _end(run, end);
  }

  Future<Turn> _loop(_Run run) async {
    final conversation = _orThrow(await _conversations.find(run.id));
    if (conversation == null) return Turn.idle;
    final model = await _model(conversation);
    final sessions = await _activeSessions(conversation, run.cancel);
    final tools = _Tools(sessions);
    final window = _windows.putIfAbsent((
      run.id,
      model.id,
    ), () => ContextWindow(tokens: model.info?.contextWindow));

    for (var step = 0; ; step++) {
      if (run.cancel.isCancelled) return _stopped(run);
      final history = _orThrow(await _messages.readConversation(run.id));
      if (step == maxSteps) {
        await _note(run, history, MessageNotice.stepLimit);
        return const Turn(TurnPhase.interrupted);
      }
      final fitted = window.fit(
        LlmRequest(
          model: model.id,
          system: systemPrompt(_now()),
          // Un fournisseur refuse une conversation qui commence par le modèle.
          messages: toLlmMessages(
            history,
            tools.aliases,
          ).skipWhile((message) => message is! LlmUserMessage).toList(),
          tools: tools.definitions,
          maxOutputTokens: model.info?.maxOutputTokens,
        ),
      );
      final reply = await _generate(
        run,
        _provider(model.provider),
        fitted,
        tools,
      );
      if (reply.done case final done?) {
        window.learn(fitted.request, done.inputTokens);
      }
      if (reply.end != GenerationEnd.complete) {
        if (run.cancel.isCancelled) return _stopped(run);
        return Turn(
          reply.end == GenerationEnd.failed
              ? TurnPhase.failed
              : TurnPhase.interrupted,
          failure: reply.failure,
        );
      }
      final message = run.draft!;
      if (message.toolCalls.isEmpty) return const Turn(TurnPhase.done);
      await _runTools(run, message, reply.toolCalls, history);
    }
  }

  /// Fournisseur et modèle à utiliser, ou l'échec qui explique pourquoi non.
  Future<({AiProviderType provider, String id, LlmModel? info})> _model(
    Conversation conversation,
  ) async {
    final configs = <AiProviderConfig>[];
    final catalogs = <AiProviderType, ModelCatalog?>{};
    for (final type in AiProviderType.values) {
      if (_orThrow(await _aiProviders.find(type)) case final config?) {
        configs.add(config);
        catalogs[type] = _orThrow(await _aiProviders.readCatalog(type));
      }
    }
    final choice = ModelChoice.resolve(
      configs: configs,
      catalogOf: (type) => catalogs[type],
      provider: conversation.provider,
      model: conversation.model,
    );
    return switch (choice) {
      ModelReady(:final provider, :final model) => (
        provider: provider,
        id: model,
        info: (catalogs[provider] ?? ModelCatalog.builtIn(provider)).find(
          model,
        ),
      ),
      NoProvider() || KeyMissing() => throw const AiKeyInvalid(),
      ModelGone() => throw const AiModelUnknown(),
    };
  }

  /// Serveurs actifs ici et connectés. Au lancement de l'app, laisse aux
  /// connexions le temps d'aboutir.
  Future<List<ServerSession>> _activeSessions(
    Conversation conversation,
    CancelToken cancel,
  ) async {
    List<ServerSession> active() => [
      for (final session in _servers.current)
        if (conversation.activeServerIds.contains(session.server.id)) session,
    ];
    bool ready() => active().every((s) => s.phase != SessionPhase.connecting);
    if (!ready()) {
      await Future.any([
        _servers.watch().firstWhere(
          (_) => ready(),
          orElse: () => const <ServerSession>[],
        ),
        Future<void>.delayed(_connectionWait),
        cancel.whenCancelled,
      ]);
    }
    return [
      for (final session in active())
        if (session.isConnected) session,
    ];
  }

  Future<GenerationResult> _generate(
    _Run run,
    LlmProvider provider,
    FittedRequest fitted,
    _Tools tools,
  ) async {
    final started = Message(
      id: newId(),
      conversationId: run.id,
      role: MessageRole.assistant,
      createdAt: _nextDate(),
      status: MessageStatus.streaming,
      omittedMessages: fitted.omittedMessages,
    );
    // La base peut avoir un temps de retard : garder ce qui était affiché.
    _show(run, Turn(TurnPhase.waiting, live: run.draft));
    run.draft = null;

    String? preparing;
    Timer? display;
    Timer? save;
    late final Generation generation;
    void show() {
      display = null;
      final draft = run.draft = started.copyWith(text: generation.text);
      _show(run, Turn(TurnPhase.generating, live: draft, preparing: preparing));
    }

    generation = Generation(
      provider,
      fitted.request.copyWith(messages: fenceResults(fitted.request.messages)),
      onEvent: (event) {
        switch (event) {
          case LlmTextDelta():
          case LlmToolCallStarted():
            if (event is LlmToolCallStarted) {
              preparing = tools.aliases[event.name]?.toolName ?? event.name;
            }
            display ??= Timer(_displayInterval, show);
            // Par lots : une écriture par fragment userait le stockage.
            save ??= Timer(_saveInterval, () {
              save = null;
              if (run.draft case final draft?) {
                run.saving = run.saving.then((_) => _messages.save(draft));
              }
            });
          case LlmRetrying(:final failure, :final delay):
            _show(
              run,
              Turn(TurnPhase.waiting, failure: failure, retryIn: delay),
            );
          default:
        }
      },
    );
    unawaited(run.cancel.whenCancelled.then((_) => generation.stop()));
    final result = await generation.result;
    display?.cancel();
    save?.cancel();
    await run.saving;

    final done = result.done;
    if (done == null) {
      if (result.text.trim().isEmpty) {
        // Rien à garder ; un premier enregistrement a pu avoir lieu.
        run.draft = null;
        await _messages.delete(started.id);
        return result;
      }
      await _keep(
        run,
        started.copyWith(text: result.text, status: MessageStatus.interrupted),
      );
      return result;
    }
    await _keep(
      run,
      Message(
        id: started.id,
        conversationId: run.id,
        role: MessageRole.assistant,
        createdAt: started.createdAt,
        text: done.message.text,
        toolCalls: [for (final call in result.toolCalls) tools.toolCall(call)],
        native: switch (done.message.native) {
          final native? => NativeContent(native.source, native.blocks),
          null => null,
        },
        notice: switch (done.stop) {
          LlmStop.maxTokens => MessageNotice.maxTokens,
          LlmStop.refusal => MessageNotice.refusal,
          _ => null,
        },
        omittedMessages: fitted.omittedMessages,
      ),
    );
    return result;
  }

  Future<void> _runTools(
    _Run run,
    Message message,
    List<LlmToolCall> requested,
    List<Message> history,
  ) async {
    final results = [
      for (final past in history)
        for (final call in past.toolCalls) ?call.result?.text,
    ];
    final userTexts = [
      for (final past in history)
        if (past.role == MessageRole.user) past.text,
    ];
    var current = message;
    for (final (index, call) in message.toolCalls.indexed) {
      Future<void> set(ToolCall changed) {
        final calls = [...current.toolCalls]..[index] = changed;
        current = current.copyWith(toolCalls: calls);
        return _keep(run, current);
      }

      if (run.cancel.isCancelled) {
        await set(call.copyWith(state: ToolCallState.cancelled));
        continue;
      }
      final raw = requested[index];
      final outcome = await _executor.run(
        ToolRequest(
          serverId: call.serverId,
          serverName: call.serverName,
          toolName: call.toolName,
          arguments: raw.arguments,
          rawArguments: raw.rawArguments,
          origin: ActionOrigin.model,
          conversationId: run.id,
          position: index + 1,
          total: message.toolCalls.length,
          fromResults: argumentsFromResults(
            call.arguments,
            results: results,
            userTexts: userTexts,
          ),
        ),
        cancel: run.cancel,
        onApproval: (approval) {
          run.pauseClock();
          _show(
            run,
            Turn(
              TurnPhase.awaitingConfirmation,
              live: current,
              approval: approval,
            ),
          );
          unawaited(
            approval.answered.then((_) {
              run.resumeClock();
              if (_turns[run.id]?.approval == approval) {
                _show(run, Turn(TurnPhase.runningTool, live: current));
              }
            }),
          );
        },
        onRunning: () async {
          final calls = [...current.toolCalls]
            ..[index] = call.copyWith(state: ToolCallState.running);
          final running = current.copyWith(toolCalls: calls);
          final saved = await _messages.save(running);
          if (saved is Ok) {
            current = run.draft = running;
            _show(run, Turn(TurnPhase.runningTool, live: running));
          }
          return saved;
        },
      );
      await set(
        call.copyWith(
          state: outcome.state,
          result: outcome.result,
          problem: outcome.problem,
          duration: outcome.duration,
        ),
      );
      if (outcome.result?.text case final text?) results.add(text);
    }
  }

  /// Enregistre l'état exact de [message], et le montre.
  Future<void> _keep(_Run run, Message message) async {
    run.draft = message;
    _show(
      run,
      Turn(
        message.toolCalls.isEmpty
            ? TurnPhase.generating
            : TurnPhase.runningTool,
        live: message,
      ),
    );
    _orThrow(await _messages.save(message));
  }

  Future<Turn> _stopped(_Run run) async {
    if (run.timedOut) {
      await _note(
        run,
        _orThrow(await _messages.readConversation(run.id)),
        MessageNotice.timeLimit,
      );
    }
    return const Turn(TurnPhase.interrupted);
  }

  Future<void> _note(
    _Run run,
    List<Message> history,
    MessageNotice notice,
  ) async {
    if (history.lastOrNull case final last?
        when last.role == MessageRole.assistant) {
      run.draft = last.copyWith(notice: notice);
      await _messages.save(run.draft!);
    }
  }

  Future<Result<void>> _saveUserMessage(String id, String text) async {
    final message = Message(
      id: newId(),
      conversationId: id,
      role: MessageRole.user,
      createdAt: _nextDate(),
      text: text,
    );
    final saved = await _messages.save(message);
    if (saved is Err) return saved;
    return _conversations.update(
      id,
      (conversation) => conversation.copyWith(
        title: conversation.title.isEmpty ? titleFrom(text) : null,
        draft: '',
        updatedAt: message.createdAt,
      ),
    );
  }

  /// Toujours croissante : l'ordre des messages en dépend, même si l'horloge du
  /// téléphone recule.
  DateTime _nextDate() {
    final now = _now().toUtc();
    return _last = now.isAfter(_last)
        ? now
        : _last.add(const Duration(microseconds: 1));
  }

  static T _orThrow<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// Début du premier message, coupé à un mot.
String titleFrom(String text) {
  final line = text.trim().split('\n').first.trim();
  if (line.runes.length <= 60) return line;
  final start = String.fromCharCodes(line.runes.take(60));
  final space = start.lastIndexOf(' ');
  return '${space > 30 ? start.substring(0, space) : start}…';
}

/// Outils proposés au modèle, figés pour la durée d'un tour.
class _Tools {
  _Tools(List<ServerSession> sessions)
    : aliases = ToolAliases([
        for (final session in sessions)
          for (final tool in session.catalog?.tools ?? const <McpTool>[])
            (
              serverId: session.server.id,
              serverName: session.server.name,
              toolName: tool.name,
            ),
      ]) {
    final byRef = {
      for (final session in sessions)
        for (final tool in session.catalog?.tools ?? const <McpTool>[])
          (session.server.id, tool.name): tool,
    };
    definitions = [
      for (final MapEntry(key: alias, value: ref) in aliases.byAlias.entries)
        toLlmTool(alias, byRef[(ref.serverId, ref.toolName)]!),
    ];
  }

  final ToolAliases aliases;
  late final List<LlmTool> definitions;

  /// Un nom que l'app n'a pas proposé ne désigne aucun serveur.
  ToolCall toolCall(LlmToolCall call) {
    final ref = aliases[call.name];
    return ToolCall(
      id: call.id,
      serverId: ref?.serverId ?? '',
      serverName: ref?.serverName ?? '',
      toolName: ref?.toolName ?? call.name,
      arguments: call.arguments ?? {'INVALID_JSON': call.rawArguments},
    );
  }
}

class _Run {
  _Run(this.id, this._left, this._now);

  final String id;
  final DateTime Function() _now;
  final cancel = CancelToken();
  final finished = Completer<void>();

  /// Message en cours, à enregistrer si l'app est mise de côté.
  Message? draft;
  Future<void> saving = Future.value();
  bool timedOut = false;

  Duration _left;
  Timer? _timer;
  DateTime? _since;

  void resumeClock() {
    if (_timer != null) return;
    _since = _now();
    _timer = Timer(_left, () {
      if (cancel.isCancelled) return;
      timedOut = true;
      cancel.cancel();
    });
  }

  void pauseClock() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    final spent = _now().difference(_since!);
    _left = spent >= _left ? Duration.zero : _left - spent;
  }
}
