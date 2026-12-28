import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/ai_accounts.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/ai_providers/domain/context_window.dart';
import 'package:hubwren/features/ai_providers/domain/generation.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';
import 'package:hubwren/features/ai_providers/domain/retrying_provider.dart';
import 'package:hubwren/features/ai_providers/domain/tool_aliases.dart';
import 'package:hubwren/features/chat/domain/llm_history.dart';
import 'package:hubwren/features/chat/domain/message.dart';

import '../support/fake_llm_provider.dart';
import '../support/fakes.dart';

ToolRef ref(String server, String tool, {String? id}) =>
    (serverId: id ?? server, serverName: server, toolName: tool);

LlmDone done([String text = 'ok', List<LlmToolCall> calls = const []]) =>
    LlmDone(
      stop: LlmStop.endTurn,
      message: LlmAssistantMessage(text: text, toolCalls: calls),
      inputTokens: 1,
      outputTokens: 1,
    );

void main() {
  group('alias d’outils', () {
    final valid = RegExp(r'^[A-Za-z][A-Za-z0-9_-]{0,63}$');

    test('lisibles, valides, réversibles', () {
      final tools = [
        ref('Notes', 'add'),
        ref('Notes', 'liste/tout'),
        ref('2 météo à Paris', 'get.time'),
        ref('Notes', 'x' * 200),
        ref('Notes', '${'x' * 199}y'),
        ref('日本', '検索'),
        ref('日本', '更新'),
      ];
      final aliases = ToolAliases(tools);
      expect(aliases.byAlias, hasLength(tools.length));
      expect(aliases.byAlias.keys, everyElement(matches(valid)));
      expect(aliases.of('Notes', 'add'), 'Notes__add');
      for (final tool in tools) {
        expect(aliases[aliases.of(tool.serverId, tool.toolName)!], tool);
      }
      expect(aliases['inconnu'], isNull);
    });

    test('même outil sur deux serveurs homonymes ; ordre sans effet', () {
      final tools = [
        ref('Notes', 'add', id: '1'),
        ref('Notes', 'add', id: '2'),
      ];
      final aliases = ToolAliases(tools);
      expect(aliases.byAlias, hasLength(2));
      expect(
        ToolAliases(tools.reversed).of('1', 'add'),
        aliases.of('1', 'add'),
      );
    });
  });

  group('nouvel essai', () {
    const request = LlmRequest(model: 'm', messages: [LlmUserMessage('a')]);
    const down = [LlmFailed(ServiceUnavailable())];

    List<LlmEvent> play(FakeLlmProvider inner, {LlmRequest request = request}) {
      final events = <LlmEvent>[];
      fakeAsync((async) {
        RetryingLlmProvider(
          inner,
          random: () => 0,
        ).send(request).listen(events.add);
        async.elapse(const Duration(minutes: 5));
      });
      return events;
    }

    test('panne passagère, puis succès', () {
      final inner = FakeLlmProvider([
        down,
        [done()],
      ]);
      final events = play(inner);
      expect((events.first as LlmRetrying).delay, const Duration(seconds: 1));
      expect(events.last, isA<LlmDone>());
      expect(inner.requests, hasLength(2));
    });

    test('nombre d’essais borné', () {
      final inner = FakeLlmProvider([down]);
      expect(play(inner).last, isA<LlmFailed>());
      expect(inner.requests, hasLength(3));
    });

    test('jamais après une clé refusée, du texte ou un délai trop long', () {
      for (final events in [
        const [LlmFailed(AiKeyInvalid())],
        const [LlmFailed(AiQuotaExceeded())],
        const [LlmTextDelta('a'), LlmFailed(ConnectionLost())],
        const [LlmFailed(RateLimited(retryAfter: Duration(minutes: 10)))],
      ]) {
        final inner = FakeLlmProvider([events]);
        expect(play(inner).last, isA<LlmFailed>());
        expect(inner.requests, hasLength(1));
      }
    });

    test('jamais après un outil exécuté', () {
      final inner = FakeLlmProvider([down]);
      play(
        inner,
        request: const LlmRequest(
          model: 'm',
          messages: [
            LlmToolResultsMessage([LlmToolResult(callId: 'a', content: '')]),
          ],
        ),
      );
      expect(inner.requests, hasLength(1));
    });

    test('délai demandé respecté ; annuler l’attente n’envoie rien', () {
      final inner = FakeLlmProvider([
        const [LlmFailed(RateLimited(retryAfter: Duration(seconds: 20)))],
      ]);
      fakeAsync((async) {
        final running = RetryingLlmProvider(inner).send(request).listen((_) {});
        async.elapse(const Duration(seconds: 19));
        expect(inner.requests, hasLength(1));
        unawaited(running.cancel());
        async.elapse(const Duration(minutes: 1));
        expect(inner.requests, hasLength(1));
      });
    });
  });

  group('réponse en cours', () {
    const request = LlmRequest(model: 'm', messages: [LlmUserMessage('a')]);
    final call = LlmToolCall.of(id: 'a', name: 'x', arguments: const {});

    test('entière', () async {
      final generation = Generation(
        FakeLlmProvider([
          [
            const LlmTextDelta('ok'),
            done('ok', [call]),
          ],
        ]),
        request,
      );
      final result = await generation.result;
      expect(result.end, GenerationEnd.complete);
      expect(result.toolCalls, [call]);
    });

    test('arrêtée : texte gardé, appel vu mais jamais exécutable', () async {
      final provider = FakeLlmProvider([
        [
          const LlmTextDelta('Déb'),
          const LlmTextDelta('ut'),
          LlmToolCallComplete(call),
        ],
      ]);
      final started = Completer<void>();
      final generation = Generation(
        provider,
        request,
        onEvent: (event) {
          if (event is LlmToolCallComplete) started.complete();
        },
      );
      await started.future;
      generation
        ..stop()
        ..stop();
      final result = await generation.result;
      expect(result.end, GenerationEnd.interrupted);
      expect(result.text, 'Début');
      expect(result.toolCalls, isEmpty);
      expect(provider.cancelled, 1);
    });

    test('réseau coupé : interrompue avec du texte, échouée sans', () async {
      const cut = LlmFailed(ConnectionLost());
      final partial = await Generation(
        FakeLlmProvider([
          const [LlmTextDelta('a'), cut],
        ]),
        request,
      ).result;
      expect((partial.end, partial.text), (GenerationEnd.interrupted, 'a'));
      final empty = await Generation(
        FakeLlmProvider([
          const [cut],
        ]),
        request,
      ).result;
      expect(empty.end, GenerationEnd.failed);
      expect(empty.failure, isA<ConnectionLost>());
    });
  });

  group('fenêtre de contexte', () {
    List<LlmMessage> turn(int n, {int result = 300}) => [
      LlmUserMessage('question $n'),
      LlmAssistantMessage(
        text: '',
        toolCalls: [LlmToolCall.of(id: 'c$n', name: 'x', arguments: const {})],
      ),
      LlmToolResultsMessage([
        LlmToolResult(callId: 'c$n', content: 'r' * result),
      ]),
      LlmAssistantMessage(text: 'réponse $n'),
    ];
    LlmRequest request(List<LlmMessage> messages) =>
        LlmRequest(model: 'm', messages: messages);

    /// Chaque résultat suit son appel, et le premier message est de
    /// l'utilisateur.
    void expectValid(List<LlmMessage> messages) {
      expect(messages.first, isA<LlmUserMessage>());
      for (final (index, message) in messages.indexed) {
        if (message is LlmToolResultsMessage) {
          final previous = messages[index - 1] as LlmAssistantMessage;
          expect(
            message.results.map((r) => r.callId),
            previous.toolCalls.map((c) => c.id),
          );
        } else if (index > 0) {
          final previous = messages[index - 1];
          final open =
              previous is LlmAssistantMessage && previous.toolCalls.isNotEmpty;
          expect(open, false);
        }
      }
    }

    test('assez de place : rien ne change', () {
      final messages = turn(1);
      final fitted = ContextWindow(tokens: 100000).fit(request(messages));
      expect(fitted.omittedMessages, 0);
      expect(fitted.request.messages, hasLength(4));
    });

    test('résultat énorme tronqué avec mention', () {
      final fitted = ContextWindow(tokens: 100000)
          .fit(request(turn(1, result: 100000)));
      final results = fitted.request.messages[2] as LlmToolResultsMessage;
      expect(
        results.results.single.content,
        endsWith('[résultat tronqué : 60000 caractères omis]'),
      );
    });

    test('longue conversation : anciens tours retirés, premier gardé', () {
      final messages = [for (var n = 1; n <= 50; n++) ...turn(n)];
      final window = ContextWindow(tokens: 2000);
      final fitted = window.fit(request(messages));
      expectValid(fitted.request.messages);
      expect(fitted.omittedMessages, greaterThan(100));
      expect(
        (fitted.request.messages.first as LlmUserMessage).text,
        startsWith('question 1\n'),
      );
      expect(
        (fitted.request.messages.last as LlmAssistantMessage).text,
        'réponse 50',
      );
      expect(window.estimate(fitted.request), lessThanOrEqualTo(1500));
      expect(messages, hasLength(200));
    });

    test('un seul tour trop long : premiers appels retirés', () {
      final messages = [
        const LlmUserMessage('question'),
        for (var n = 0; n < 40; n++) ...turn(n, result: 5000).sublist(1, 3),
      ];
      final window = ContextWindow(tokens: 4000);
      final fitted = window.fit(request(messages));
      expectValid(fitted.request.messages);
      expect(fitted.omittedMessages, greaterThan(0));
      expect(window.estimate(fitted.request), lessThanOrEqualTo(3000));
      expect(
        (fitted.request.messages.last as LlmToolResultsMessage)
            .results
            .single
            .callId,
        'c39',
      );
    });

    test('double troncature : une seule mention, total exact', () {
      final once = truncateResult('a' * 1000, 500);
      expect(
        truncateResult(once, 100),
        '${'a' * 100}\n[résultat tronqué : 900 caractères omis]',
      );
      expect(truncateResult('ab👋', 3), startsWith('ab\n'));
    });

    test('estimation corrigée par le fournisseur', () {
      final window = ContextWindow(tokens: 100000);
      final big = request([LlmUserMessage('a' * 4000)]);
      final before = window.estimate(big);
      window.learn(big, 2000);
      expect(window.estimate(big), greaterThan(before));
    });
  });

  group('historique', () {
    Message message(
      MessageRole role, {
      String text = '',
      MessageStatus status = MessageStatus.complete,
      List<ToolCall> calls = const [],
    }) => Message(
      id: 'i',
      conversationId: 'c',
      role: role,
      createdAt: DateTime.utc(2027),
      text: text,
      status: status,
      toolCalls: calls,
      native: const NativeContent('claude/m', [
        {'type': 'text', 'text': 'x'},
      ]),
    );
    ToolCall call(String id, ToolCallState state, [ToolResult? result]) =>
        ToolCall(
          id: id,
          serverId: 's',
          toolName: 'add',
          arguments: const {},
          state: state,
          result: result,
        );

    test('chaque appel a un résultat, même sans exécution', () {
      final aliases = ToolAliases([ref('Notes', 'add', id: 's')]);
      final history = toLlmMessages([
        message(MessageRole.user, text: 'a'),
        message(
          MessageRole.assistant,
          calls: [
            call('1', ToolCallState.done, const ToolResult('fait')),
            call('2', ToolCallState.refused),
            call('3', ToolCallState.unknown),
          ],
        ),
      ], aliases);
      final reply = history[1] as LlmAssistantMessage;
      expect(reply.toolCalls.map((c) => c.name).toSet(), {'Notes__add'});
      expect(reply.native!.source, 'claude/m');
      final results = (history[2] as LlmToolResultsMessage).results;
      expect(results.map((r) => (r.callId, r.isError)), [
        ('1', false),
        ('2', true),
        ('3', true),
      ]);
      expect(results[2].content, contains('a pu être exécuté'));
    });

    test('réponse interrompue : texte seul ; réponse vide : ignorée', () {
      final history = toLlmMessages([
        message(
          MessageRole.assistant,
          text: 'Début',
          status: MessageStatus.interrupted,
          calls: [call('1', ToolCallState.cancelled)],
        ),
        message(MessageRole.assistant, status: MessageStatus.failed),
      ], ToolAliases(const []));
      final only = history.single as LlmAssistantMessage;
      expect(only.toolCalls, isEmpty);
      expect(only.native, isNull);
    });
  });

  group('comptes', () {
    late Fakes fakes;
    late DateTime now;
    late AiAccounts accounts;
    const type = AiProviderType.openai;
    const key = 'sk-0123456789abcdefghij';

    setUp(() {
      fakes = Fakes();
      now = DateTime.utc(2027);
      accounts = AiAccounts(
        repository: fakes.aiProviders,
        secrets: fakes.secrets,
        provider: (_) => fakes.llm,
        now: () => now,
      );
    });

    test('contrôle de la saisie : une aide, sauf clé inutilisable', () {
      expect(AiAccounts.checkKey(type, ' $key\n'), isNull);
      expect(AiAccounts.checkKey(type, 'sk-court'), KeyWarning.tooShort);
      expect(
        AiAccounts.checkKey(type, 'sk-ant-0123456789abcdef'),
        KeyWarning.unusualStart,
      );
      expect(AiAccounts.checkKey(type, '$keyé'), KeyWarning.unusable);
      expect(
        AiAccounts.checkKey(AiProviderType.gemini, 'AQ.0123456789abcdefghij'),
        isNull,
      );
    });

    test('enregistrer, tester, remplacer, supprimer', () async {
      expect(await accounts.saveKey(type, ' $key '), isA<Ok<void>>());
      expect(fakes.secrets.values[SecretKey.aiKey('openai')]!.reveal(), key);
      final config = fakes.aiProviders.rows[type]!;
      expect(config.defaultModel, builtInModels[type]!.first.id);
      expect((await accounts.keyHint(type) as Ok<String?>).value, 'ghij');

      expect(await accounts.testKey(type), isA<Ok<void>>());
      expect(fakes.aiProviders.rows[type]!.lastTestedAt, now);
      await accounts.setDefaultModel(type, 'm2');

      await accounts.saveKey(type, '${key}2');
      expect(fakes.aiProviders.rows[type]!.defaultModel, 'm2');
      expect(fakes.aiProviders.rows[type]!.lastTestedAt, isNull);

      await accounts.deleteKey(type);
      expect(fakes.secrets.values, isEmpty);
      await accounts.setDefaultModel(type, 'm1');
      expect(fakes.aiProviders.rows, isEmpty);
    });

    test(
      'échec du coffre ou de la base : rien d’enregistré à moitié',
      () async {
        fakes.secrets.failure = const VaultUnavailable();
        expect(await accounts.saveKey(type, key), isA<Err<void>>());
        expect(fakes.aiProviders.rows, isEmpty);
        fakes.secrets.failure = null;
        fakes.aiProviders.failure = const DatabaseFailure();
        expect(await accounts.saveKey(type, key), isA<Err<void>>());
        expect(fakes.secrets.values, isEmpty);
      },
    );

    test('modèles : sans clé, en cache 24 h, puis repli', () async {
      expect((await accounts.models(type)).isBuiltIn, true);
      expect(fakes.llm.listed, 0);
      await accounts.saveKey(type, key);
      expect((await accounts.models(type)).models, hasLength(2));
      now = now.add(const Duration(hours: 23));
      await accounts.models(type);
      expect(fakes.llm.listed, 1);
      now = now.add(const Duration(hours: 2));
      fakes.llm.models = const Err(NetworkOffline());
      expect((await accounts.models(type)).models, hasLength(2));
      expect(fakes.llm.listed, 2);
    });

    test('modèle d’une conversation', () {
      const config = AiProviderConfig(type: type, defaultModel: 'm1');
      final catalog = ModelCatalog(const [LlmModel(id: 'm1')], now);
      ModelChoice resolve({
        List<AiProviderConfig> configs = const [config],
        AiProviderType? provider,
        String? model,
        ModelCatalog? known,
      }) => ModelChoice.resolve(
        configs: configs,
        catalogOf: (_) => known ?? catalog,
        provider: provider,
        model: model,
      );
      expect(resolve(configs: const []), isA<NoProvider>());
      expect((resolve() as ModelReady).model, 'm1');
      expect(resolve(provider: AiProviderType.claude), isA<KeyMissing>());
      expect((resolve(model: 'vieux') as ModelGone).model, 'vieux');
      expect(
        resolve(model: 'vieux', known: ModelCatalog.builtIn(type)),
        isA<ModelReady>(),
      );
    });
  });
}
