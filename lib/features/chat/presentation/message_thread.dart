import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/art.dart';
import '../../../core/presentation/common.dart';
import '../../../core/presentation/glass.dart';
import '../../permissions/domain/tool_approval.dart';
import '../domain/chat_engine.dart';
import '../domain/message.dart';
import 'anchored_scroll.dart';
import 'chat_state.dart';
import 'conversation_actions.dart';
import 'conversation_options.dart';
import 'markdown_view.dart';
import 'tool_call_card.dart';

class MessageThread extends ConsumerStatefulWidget {
  const MessageThread({
    required this.conversationId,
    required this.messages,
    required this.onTop,
    super.key,
  });

  final String conversationId;
  final List<Message> messages;

  /// Demande les messages plus anciens, `null` s'il n'y en a plus.
  final VoidCallback? onTop;

  @override
  ConsumerState<MessageThread> createState() => MessageThreadState();
}

class MessageThreadState extends ConsumerState<MessageThread> {
  final _scroll = ScrollController();
  final _anchor = ScrollAnchor();
  final _away = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      _away.value = _scroll.offset > 200;
      if (_scroll.position.extentAfter < 600) widget.onTop?.call();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _away.dispose();
    super.dispose();
  }

  void toBottom() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Un message de l'utilisateur et tout ce qui y répond forment un élément.
  static List<List<Message>> _turns(List<Message> messages) {
    final turns = <List<Message>>[];
    for (final message in messages) {
      if (turns.isEmpty || message.role == MessageRole.user) turns.add([]);
      turns.last.add(message);
    }
    return turns;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final turns = _turns(widget.messages);
    if (turns.isEmpty) {
      return Padding(
        padding: MediaQuery.paddingOf(context),
        child: CenteredMessage(scene: Scene.message, message: l10n.chatStart),
      );
    }
    final inset = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        ListView.builder(
          controller: _scroll,
          reverse: true,
          physics: AnchoredScrollPhysics(_anchor),
          padding: EdgeInsets.fromLTRB(
            16,
            inset.top + 16,
            16,
            inset.bottom + 12,
          ),
          itemCount: turns.length,
          itemBuilder: (_, index) {
            final turn = turns[turns.length - 1 - index];
            return index == 0
                ? GrowthReporter(
                    anchor: _anchor,
                    child: _LastTurn(widget.conversationId, turn),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final message in turn)
                        MessageView(message, key: ValueKey(message.id)),
                    ],
                  );
          },
        ),
        Positioned(
          right: 16,
          bottom: inset.bottom + 8,
          child: ValueListenableBuilder(
            valueListenable: _away,
            builder: (_, away, _) => away
                ? FloatingActionButton.small(
                    heroTag: null,
                    tooltip: l10n.chatToBottom,
                    onPressed: toBottom,
                    child: const Icon(Icons.arrow_downward),
                  )
                : const SizedBox(),
          ),
        ),
      ],
    );
  }
}

/// Seul élément reconstruit pendant l'écriture d'une réponse.
class _LastTurn extends ConsumerWidget {
  const _LastTurn(this.id, this.messages);

  final String id;
  final List<Message> messages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final turn = ref.watch(turnProvider(id)).value ?? Turn.idle;
    final live = turn.live;
    final shown = [
      for (final message in messages) message.id == live?.id ? live! : message,
      if (live != null && messages.every((message) => message.id != live.id))
        live,
    ];
    final waiting = turn.approval == null || turn.approval!.isAnswered
        ? null
        : turn.approval;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final message in shown)
          MessageView(
            message,
            key: ValueKey(message.id),
            canDelete: !turn.isRunning,
            approvalFor: waiting != null && message.id == live?.id
                ? (index) => index == waiting.position - 1 ? waiting : null
                : null,
          ),
        _TurnStatus(id, turn, shown.last),
      ],
    );
  }
}

/// Ce qui se passe, ou ce que l'utilisateur peut faire, sous le dernier
/// message.
class _TurnStatus extends ConsumerWidget {
  const _TurnStatus(this.id, this.turn, this.last);

  final String id;
  final Turn turn;
  final Message last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final engine = ref.read(chatEngineProvider);
    Widget working(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const WorkingBird(),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
    if (turn.isRunning) {
      return switch (turn) {
        Turn(phase: TurnPhase.awaitingConfirmation) => const SizedBox(),
        Turn(retryIn: final delay?, :final failure?) => working(
          '${describe(failure, l10n).message} '
          '${l10n.chatRetryIn(delay.inSeconds)}',
        ),
        Turn(preparing: final tool?) => working(l10n.chatPreparing(tool)),
        Turn(phase: TurnPhase.runningTool) => working(l10n.chatToolRunning),
        Turn(phase: TurnPhase.waiting) => working(l10n.chatThinking),
        _ => const SizedBox(height: 12),
      };
    }

    final failure = turn.failure is Cancelled ? null : turn.failure;
    final unanswered = last.role == MessageRole.user;
    final unfinished = last.toolCalls.isNotEmpty;
    final cut = last.status != MessageStatus.complete;
    if (failure == null && !unanswered && !unfinished && !cut) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => engine.retry(id),
          icon: const Icon(Icons.refresh, size: 18),
          label: Text(l10n.chatRegenerate),
        ),
      );
    }
    final text = failure == null ? null : describe(failure, l10n);
    final action = text?.action;
    void Function()? special() => switch (action) {
      FailureAction.openSettings => () => context.go(AppRoutes.aiProviders),
      FailureAction.changeModel => () => showConversationOptions(context, id),
      FailureAction.newConversation => () => startConversation(context, ref),
      _ => null,
    };
    return Glass(
      radius: 20,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text?.message ??
                (unanswered ? l10n.chatNoReply : l10n.chatInterrupted),
          ),
          if (last.toolCalls.any((c) => c.state == ToolCallState.unknown))
            Text(l10n.toolProblemNoAnswer),
          Wrap(
            spacing: 8,
            children: [
              if (special() case final run?)
                TextButton(onPressed: run, child: Text(action!.label(l10n))),
              TextButton(
                onPressed: () => engine.retry(id),
                child: Text(
                  unfinished
                      ? l10n.chatResume
                      : cut
                      ? l10n.chatRegenerate
                      : l10n.actionRetry,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _Action { copy, delete }

class MessageView extends ConsumerWidget {
  const MessageView(
    this.message, {
    this.canDelete = true,
    this.approvalFor,
    super.key,
  });

  final Message message;
  final bool canDelete;
  final ToolApproval? Function(int index)? approvalFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final menu = PopupMenuButton<_Action>(
      tooltip: l10n.messageMenu,
      icon: Icon(Icons.more_horiz, size: 20, color: colors.onSurfaceVariant),
      onSelected: (action) async {
        switch (action) {
          case _Action.copy:
            await copyText(context, message.text);
          case _Action.delete:
            await _delete(context, ref);
        }
      },
      itemBuilder: (_) => [
        if (message.text.isNotEmpty)
          PopupMenuItem(value: _Action.copy, child: Text(l10n.actionCopy)),
        if (canDelete)
          PopupMenuItem(value: _Action.delete, child: Text(l10n.actionDelete)),
      ],
    );

    if (message.role == MessageRole.user) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            menu,
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  border: Border.all(color: glassEdge(theme.brightness)),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(22),
                    topRight: Radius.circular(22),
                    bottomLeft: Radius.circular(22),
                    bottomRight: Radius.circular(6),
                  ),
                ),
                child: SelectableText(
                  message.text,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final streaming = message.status == MessageStatus.streaming;
    final note = switch (message.notice) {
      MessageNotice.maxTokens => l10n.noticeMaxTokens,
      MessageNotice.refusal => l10n.noticeRefusal,
      MessageNotice.stepLimit => l10n.noticeStepLimit,
      MessageNotice.timeLimit => l10n.noticeTimeLimit,
      null =>
        message.status == MessageStatus.interrupted
            ? l10n.chatInterrupted
            : null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (message.omittedMessages > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              l10n.noticeOmitted(message.omittedMessages),
              style: muted,
            ),
          ),
        if (message.text.isNotEmpty) MarkdownView(message.text),
        for (final (index, call) in message.toolCalls.indexed)
          ToolCallCard(
            call,
            approval: approvalFor?.call(index),
            key: ValueKey((message.id, call.id)),
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(note, style: muted),
          ),
        if (!streaming && message.text.isNotEmpty)
          Align(alignment: AlignmentDirectional.centerStart, child: menu),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final accepted = await confirm(
      context,
      title: l10n.messageDeleteTitle,
      body: message.toolCalls.isEmpty ? null : l10n.messageDeleteTools,
      action: l10n.actionDelete,
    );
    if (!accepted || !context.mounted) return;
    final engine = ref.read(chatEngineProvider);
    final result = await ref.read(messageRepositoryProvider).delete(message.id);
    engine.forget(message.conversationId);
    if (result case Err(:final failure) when context.mounted) {
      showFailure(context, failure);
    }
  }
}
