import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/glass.dart';
import '../../../core/presentation/common.dart';
import '../../ai_providers/domain/ai_accounts.dart';
import '../../ai_providers/domain/ai_provider_config.dart';
import '../../ai_providers/presentation/ai_state.dart';
import '../../ai_providers/presentation/model_picker.dart';
import '../../servers/domain/server_session.dart';
import '../../servers/presentation/server_sessions.dart';
import '../../servers/presentation/server_status.dart';
import '../domain/conversation.dart';
import 'chat_state.dart';

/// Au-delà, un modèle choisit moins bien parmi ses outils.
const manyTools = 40;

typedef ToolsSummary = ({int servers, int tools, int unavailable});

/// Ce qui sera proposé au modèle au prochain message.
ToolsSummary summarizeTools(
  Conversation conversation,
  List<ServerSession> sessions,
) {
  final active = [
    for (final session in sessions)
      if (session.server.enabled &&
          conversation.activeServerIds.contains(session.server.id))
        session,
  ];
  final ready = active.where((session) => session.isConnected);
  return (
    servers: ready.length,
    tools: ready.fold(0, (sum, s) => sum + (s.catalog?.tools.length ?? 0)),
    unavailable: active.length - ready.length,
  );
}

Future<void> showConversationOptions(BuildContext context, String id) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => Glass(
        blur: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: _Options(id),
      ),
    );

/// Modèle et serveurs de la conversation, appliqués dès le message suivant.
class _Options extends ConsumerWidget {
  const _Options(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final conversation = ref.watch(conversationProvider(id)).value;
    if (conversation == null) return const SizedBox(height: 120);
    final configs = ref.watch(aiConfigsProvider).value ?? const {};
    final choice = ref.watch(modelChoiceProvider(id));
    final sessions = ref.watch(serverSessionsProvider).value ?? const [];
    final summary = summarizeTools(conversation, sessions);

    Future<void> change(Conversation Function(Conversation c) edit) async {
      final result = await ref
          .read(conversationRepositoryProvider)
          .update(id, edit);
      if (result case Err(:final failure) when context.mounted) {
        showFailure(context, failure);
      }
    }

    final (current, model) = switch (choice) {
      ModelReady(:final provider, :final model) => (provider, model),
      ModelGone(:final provider, :final model) => (provider, model),
      _ => (null, null),
    };
    return ListView(
      shrinkWrap: true,
      padding: listPadding(context, top: 0, bottom: 24),
      children: [
        const _Handle(),
        _title(context, l10n.optionsModel),
        for (final type in AiProviderType.values)
          if (configs[type] case final config?)
            _ModelTile(
              type: type,
              model: type == current ? model! : config.defaultModel,
              selected: type == current,
              onPicked: (picked) => change(
                (c) => c.copyWith(provider: () => type, model: () => picked),
              ),
            ),
        if (configs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.chatNeedsKeyBody),
          ),
        const Divider(),
        _title(context, l10n.optionsServers),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(l10n.optionsTools(summary.tools)),
        ),
        if (summary.tools > manyTools)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: theme.colorScheme.tertiary,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.optionsManyTools)),
              ],
            ),
          ),
        if (sessions.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l10n.serversEmpty),
          ),
        for (final session in sessions)
          SwitchListTile(
            value:
                session.server.enabled &&
                conversation.activeServerIds.contains(session.server.id),
            onChanged: !session.server.enabled
                ? null
                : (active) => change(
                    (c) => c.copyWith(
                      activeServerIds: active
                          ? {...c.activeServerIds, session.server.id}
                          : ({...c.activeServerIds}..remove(session.server.id)),
                    ),
                  ),
            title: Text(session.server.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ServerStatusLabel(session),
                if (session.catalog case final catalog?)
                  Text(
                    session.isConnected
                        ? l10n.serverToolCount(catalog.tools.length)
                        : l10n.optionsNotOffered,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static Widget _title(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.outline,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

class _ModelTile extends ConsumerWidget {
  const _ModelTile({
    required this.type,
    required this.model,
    required this.selected,
    required this.onPicked,
  });

  final AiProviderType type;
  final String model;
  final bool selected;
  final void Function(String model) onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name =
        ref.watch(modelCatalogProvider(type)).value?.find(model)?.name ?? model;
    return ListTile(
      selected: selected,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(type.label),
      subtitle: Text(name),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final picked = await pickModel(context, type, selected: model);
        if (picked != null) onPicked(picked);
      },
    );
  }
}
