import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../../core/presentation/glass.dart';
import '../../ai_providers/domain/ai_accounts.dart';
import '../../ai_providers/presentation/ai_state.dart';
import '../../permissions/domain/tool_approval.dart';
import '../../permissions/presentation/approval_screen.dart';
import '../../servers/presentation/network_state.dart';
import '../../servers/presentation/server_sessions.dart';
import '../domain/chat_engine.dart';
import '../domain/conversation.dart';
import '../domain/message.dart';
import 'chat_state.dart';
import 'conversation_actions.dart';
import 'conversation_options.dart';
import 'message_thread.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen(this.id, {super.key});

  final String id;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

enum _Action { rename, delete }

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  static const _page = 60;

  final _input = TextEditingController();
  final _thread = GlobalKey<MessageThreadState>();
  late final ConversationRepository _conversations;
  Timer? _draftTimer;
  bool _loaded = false;
  bool _sending = false;
  int _limit = _page;
  List<Message>? _shown;

  /// Déjà montrée : la fermer sans répondre ne la rouvre pas.
  ToolApproval? _presented;

  String get _id => widget.id;

  @override
  void initState() {
    super.initState();
    _conversations = ref.read(conversationRepositoryProvider);
    ref
      ..listenManual(conversationProvider(_id), (_, next) {
        if (next.value case final conversation? when !_loaded) {
          _loaded = true;
          if (_input.text.isEmpty) _input.text = conversation.draft;
        }
      }, fireImmediately: true)
      ..listenManual(turnProvider(_id), (before, next) {
        if (next.value case final turn?) _follow(before?.value, turn);
      }, fireImmediately: true);
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    if (_loaded) unawaited(_leave(_conversations, _id, _input.text));
    _input.dispose();
    super.dispose();
  }

  static Future<void> _leave(
    ConversationRepository conversations,
    String id,
    String draft,
  ) async {
    await conversations.update(id, (c) => c.copyWith(draft: draft.trimRight()));
    await conversations.deleteIfBlank(id);
  }

  void _follow(Turn? before, Turn turn) {
    if (turn.approval case final approval?
        when approval != _presented && !approval.isAnswered) {
      _presented = approval;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Un autre écran est ouvert par-dessus : la carte du fil suffira.
        if (!mounted || approval.isAnswered) return;
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          showApproval(context, approval);
        }
      });
    }
    if ((before?.isRunning ?? false) && !turn.isRunning && mounted) {
      final l10n = context.l10n;
      final text = turn.live?.text ?? '';
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          turn.phase == TurnPhase.done
              ? '${l10n.chatReplied} $text'
              : l10n.chatInterrupted,
          Directionality.of(context),
        ),
      );
    }
  }

  void _typed(String text) {
    _draftTimer?.cancel();
    _draftTimer = Timer(
      const Duration(milliseconds: 600),
      () => _conversations.update(_id, (c) => c.copyWith(draft: text)),
    );
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    _sending = true;
    _draftTimer?.cancel();
    final result = await ref.read(chatEngineProvider).send(_id, text);
    _sending = false;
    if (!mounted) return;
    switch (result) {
      case Ok():
        _input.clear();
        _thread.currentState?.toBottom();
      // Une réponse est déjà en cours : le texte reste à envoyer.
      case Err(failure: Cancelled()):
        break;
      case Err(:final failure):
        showFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loading = ref.watch(conversationProvider(_id));
    final conversation = loading.value;
    final messages = ref.watch(messagesProvider((id: _id, limit: _limit)));
    final list = _shown = messages.value ?? _shown;
    final running = ref.watch(
      turnProvider(_id).select((turn) => turn.value?.isRunning ?? false),
    );
    final choice = ref.watch(modelChoiceProvider(_id));
    final error = loading.error ?? messages.error;
    final offline = ref.watch(networkStateProvider) == NetworkState.offline;

    final open = error == null && conversation != null;
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        // Le fil passe sous l'en-tête.
        flexibleSpace: const Glass(
          blur: true,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          child: SizedBox.expand(),
        ),
        title: Text(
          conversation == null
              ? ''
              : conversation.title.isEmpty
              ? l10n.actionNewConversation
              : conversation.title,
        ),
        actions: [
          if (conversation != null)
            PopupMenuButton<_Action>(
              tooltip: l10n.chatMenu,
              onSelected: (action) async {
                switch (action) {
                  case _Action.rename:
                    await renameConversation(context, ref, conversation);
                  case _Action.delete:
                    final deleted = await deleteConversation(
                      context,
                      ref,
                      conversation,
                    );
                    if (deleted && context.mounted) context.go(AppRoutes.chat);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _Action.rename,
                  child: Text(l10n.chatRename),
                ),
                PopupMenuItem(
                  value: _Action.delete,
                  child: Text(l10n.actionDelete),
                ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: open
          ? Padding(
              // Le clavier pousse la saisie, qui n'est pas dans le corps.
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    NetworkBanner(offlineText: l10n.chatOffline),
                    if (choice != null) _ModelProblem(_id, choice),
                    _Composer(
                      id: _id,
                      conversation: conversation,
                      input: _input,
                      running: running,
                      ready: choice is ModelReady && !offline,
                      onChanged: _typed,
                      onSend: _send,
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: SafeArea(
        top: !open || list == null,
        bottom: !open,
        child: switch (conversation) {
          _ when error != null => CenteredMessage(
            message: describe(
              error is AppFailure ? error : const UnknownFailure(),
              l10n,
            ).message,
            actionLabel: l10n.actionRetry,
            onAction: () => ref
              ..invalidate(conversationProvider(_id))
              ..invalidate(messagesProvider),
          ),
          null when loading.hasValue => CenteredMessage(message: l10n.chatGone),
          null => const SkeletonList(),
          _ when list == null => const SkeletonList(),
          _ => MessageThread(
            key: _thread,
            conversationId: _id,
            messages: list,
            onTop: list.length < _limit
                ? null
                : () => setState(() => _limit += _page),
          ),
        },
      ),
    );
  }
}

/// Pourquoi cette conversation ne peut pas continuer en l'état.
class _ModelProblem extends StatelessWidget {
  const _ModelProblem(this.id, this.choice);

  final String id;
  final ModelChoice choice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (text, action, run) = switch (choice) {
      ModelReady() => (null, '', () {}),
      NoProvider() => (
        l10n.chatNeedsKeyBody,
        l10n.aiKeyAdd,
        () => context.go(AppRoutes.aiProviders),
      ),
      KeyMissing(:final provider) => (
        l10n.chatKeyMissing(provider.label),
        l10n.actionChangeModel,
        () => showConversationOptions(context, id),
      ),
      ModelGone(:final model) => (
        l10n.aiModelGone(model),
        l10n.actionChangeModel,
        () => showConversationOptions(context, id),
      ),
    };
    if (text == null) return const SizedBox();
    return Glass(
      blur: true,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: run,
              child: Text(action),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends ConsumerWidget {
  const _Composer({
    required this.id,
    required this.conversation,
    required this.input,
    required this.running,
    required this.ready,
    required this.onChanged,
    required this.onSend,
  });

  final String id;
  final Conversation conversation;
  final TextEditingController input;
  final bool running;
  final bool ready;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sessions = ref.watch(serverSessionsProvider).value ?? const [];
    final summary = summarizeTools(conversation, sessions);
    final model = switch (ref.watch(modelChoiceProvider(id))) {
      ModelReady(:final provider, :final model) =>
        ref.watch(modelCatalogProvider(provider)).value?.find(model)?.name ??
            model,
      _ => l10n.optionsModel,
    };
    void options() => showConversationOptions(context, id);
    return Glass(
      blur: true,
      radius: 30,
      padding: const EdgeInsets.fromLTRB(10, 4, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(model),
                  onPressed: options,
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: Icon(
                    summary.unavailable > 0 || summary.tools > manyTools
                        ? Icons.warning_amber
                        : Icons.build_outlined,
                    size: 18,
                  ),
                  label: Text(
                    [
                      l10n.serverToolCount(summary.tools),
                      if (summary.unavailable > 0)
                        l10n.optionsUnavailable(summary.unavailable),
                    ].join(' · '),
                  ),
                  onPressed: options,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  onChanged: onChanged,
                  minLines: 1,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    hintText: l10n.chatInput,
                    // La plaque de verre est déjà le champ.
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (running)
                IconButton.filledTonal(
                  tooltip: l10n.chatStop,
                  iconSize: 28,
                  icon: const Icon(Icons.stop),
                  onPressed: () => ref.read(chatEngineProvider).stop(id),
                )
              else
                ValueListenableBuilder(
                  valueListenable: input,
                  builder: (_, value, _) => IconButton.filled(
                    tooltip: l10n.chatSend,
                    iconSize: 28,
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: ready && value.text.trim().isNotEmpty
                        ? onSend
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
