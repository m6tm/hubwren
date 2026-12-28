import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/domain/fold_text.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/art.dart';
import '../../../core/presentation/common.dart';
import '../../../core/presentation/glass.dart';
import '../../ai_providers/domain/ai_provider_config.dart';
import '../../ai_providers/domain/llm_model.dart';
import '../../ai_providers/presentation/ai_state.dart';
import '../../onboarding/presentation/first_steps.dart';
import '../../onboarding/presentation/onboarding_state.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/chat_engine.dart';
import '../domain/conversation.dart';
import 'chat_state.dart';
import 'conversation_actions.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  static const _page = 40;

  final _search = TextEditingController();
  Timer? _typing;
  String _query = '';
  int _limit = _page;

  /// Dernière liste reçue, montrée pendant qu'une autre se charge.
  List<ConversationSummary>? _shown;

  @override
  void dispose() {
    _typing?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _type(String text) {
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 250), () {
      setState(() {
        _query = text.trim();
        _limit = _page;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = (search: _query, limit: _limit);
    final result = ref.watch(conversationsProvider(query));
    final list = _shown = result.value ?? _shown;
    final blank = _query.isEmpty && (list?.isEmpty ?? true);
    return Scaffold(
      appBar: bigAppBar(context, l10n.tabChat),
      floatingActionButton: blank
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => startConversation(context, ref),
              icon: const Icon(Icons.add_comment_outlined),
              label: Text(l10n.actionNewConversation),
            ),
      body: switch (result) {
        AsyncValue(:final error?) => CenteredMessage(
          message: describe(
            error is AppFailure ? error : const UnknownFailure(),
            l10n,
          ).message,
          actionLabel: l10n.actionRetry,
          onAction: () => ref.invalidate(conversationsProvider(query)),
        ),
        _ when list == null => const SkeletonList(),
        _ when blank => const _Blank(),
        _ => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: _type,
                decoration: InputDecoration(
                  hintText: l10n.chatSearch,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? CenteredMessage(message: l10n.chatNoMatch(_query))
                  : NotificationListener<ScrollEndNotification>(
                      onNotification: (scroll) {
                        if (scroll.metrics.extentAfter < 400 &&
                            list.length == _limit) {
                          setState(() => _limit += _page);
                        }
                        return false;
                      },
                      child: ListView.builder(
                        padding: listPadding(context, bottom: 88),
                        itemCount: list.length,
                        itemBuilder: (_, index) => _ConversationTile(
                          list[index],
                          query: _query,
                          key: ValueKey(list[index].conversation.id),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      },
    );
  }
}

/// Aucune conversation : les premiers pas, ou une simple invitation.
class _Blank extends ConsumerWidget {
  const _Blank();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (ref.watch(onboardingProvider) == OnboardingStage.done) {
      return CenteredMessage(
        scene: Scene.nest,
        message: l10n.conversationsEmpty,
        actionLabel: l10n.actionNewConversation,
        onAction: () => startConversation(context, ref),
      );
    }
    return ListView(
      padding: listPadding(context, bottom: 24),
      children: [
        const Center(child: Illustration(Scene.nest, height: 148)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Text(
            l10n.firstStepsTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const FirstStepsList(),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => ref
                .read(onboardingProvider.notifier)
                .move(OnboardingStage.done),
            child: Text(l10n.firstStepsHide),
          ),
        ),
      ],
    );
  }
}

enum _Action { rename, pin, delete }

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile(this.summary, {required this.query, super.key});

  final ConversationSummary summary;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final conversation = summary.conversation;
    final title = conversation.title.isEmpty
        ? l10n.chatUntitled
        : conversation.title;
    final phase = ref.watch(turnProvider(conversation.id)).value?.phase;
    final activity = switch (phase) {
      TurnPhase.awaitingConfirmation => l10n.toolStateWaiting,
      TurnPhase.waiting ||
      TurnPhase.generating ||
      TurnPhase.runningTool => l10n.chatRunning,
      _ => null,
    };
    final excerpt = summary.excerpt.replaceAll(RegExp(r'\s+'), ' ').trim();
    return Glass(
      radius: 22,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      onTap: () => context.go(AppRoutes.conversation(conversation.id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 4, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (conversation.pinned) ...[
                        Icon(
                          Icons.push_pin,
                          size: 16,
                          color: theme.colorScheme.primary,
                          semanticLabel: l10n.chatPinned,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text.rich(
                          highlight(title, query, theme),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  if (excerpt.isNotEmpty)
                    Text.rich(
                      highlight(excerpt, query, theme),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  Text(
                    [
                      ?activity,
                      relativeDate(context, conversation.updatedAt),
                      _model(ref, conversation),
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: activity == null
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.tertiary,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<_Action>(
              tooltip: l10n.serverMenu(title),
              onSelected: (action) async {
                switch (action) {
                  case _Action.rename:
                    await renameConversation(context, ref, conversation);
                  case _Action.pin:
                    await ref
                        .read(conversationRepositoryProvider)
                        .update(
                          conversation.id,
                          (c) => c.copyWith(pinned: !c.pinned),
                        );
                  case _Action.delete:
                    await deleteConversation(context, ref, conversation);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _Action.rename,
                  child: Text(l10n.chatRename),
                ),
                PopupMenuItem(
                  value: _Action.pin,
                  child: Text(
                    conversation.pinned ? l10n.chatUnpin : l10n.chatPin,
                  ),
                ),
                PopupMenuItem(
                  value: _Action.delete,
                  child: Text(l10n.actionDelete),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _model(WidgetRef ref, Conversation conversation) {
    final configs = ref.watch(aiConfigsProvider).value ?? const {};
    final type =
        conversation.provider ??
        AiProviderType.values.where(configs.containsKey).firstOrNull;
    if (type == null) return '';
    final id = conversation.model ?? configs[type]?.defaultModel;
    if (id == null) return type.label;
    return ModelCatalog.builtIn(type).find(id)?.name ?? id;
  }
}

/// [text] avec les passages de [query] en gras.
TextSpan highlight(String text, String query, ThemeData theme) {
  final sought = foldText(query);
  final folded = foldText(text);
  // Hors du plan de base, les positions des deux textes pourraient différer.
  if (sought.isEmpty || folded.length != text.length) {
    return TextSpan(text: text);
  }
  final spans = <TextSpan>[];
  var start = 0;
  for (
    var found = folded.indexOf(sought);
    found >= 0;
    found = folded.indexOf(sought, start)
  ) {
    spans
      ..add(TextSpan(text: text.substring(start, found)))
      ..add(
        TextSpan(
          text: text.substring(found, found + sought.length),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            backgroundColor: theme.colorScheme.tertiaryContainer,
            color: theme.colorScheme.onTertiaryContainer,
          ),
        ),
      );
    start = found + sought.length;
  }
  spans.add(TextSpan(text: text.substring(start)));
  return TextSpan(children: spans);
}

/// L'heure aujourd'hui, puis « Hier », le jour de la semaine, et la date.
String relativeDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();
  final local = date.toLocal();
  final now = DateTime.now();
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
  return switch (days) {
    0 => DateFormat.Hm(locale).format(local),
    1 => context.l10n.dateYesterday,
    > 1 && < 7 => DateFormat.EEEE(locale).format(local),
    _ => DateFormat.yMMMd(locale).format(local),
  };
}
