import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/domain/new_id.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../ai_providers/domain/ai_provider_config.dart';
import '../domain/conversation.dart';

/// Crée une conversation avec tous les serveurs activés, puis l'ouvre. Sans clé
/// d'IA, mène plutôt là où en ajouter une.
Future<void> startConversation(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final providers = ref.read(aiProviderRepositoryProvider);
  var hasKey = false;
  for (final type in AiProviderType.values) {
    switch (await providers.find(type)) {
      case Ok(:final value):
        hasKey = hasKey || value != null;
      case Err(:final failure):
        if (context.mounted) showFailure(context, failure);
        return;
    }
  }
  if (!context.mounted) return;
  if (!hasKey) {
    final accepted = await confirm(
      context,
      title: l10n.chatNeedsKeyTitle,
      body: l10n.chatNeedsKeyBody,
      action: l10n.aiKeyAdd,
    );
    if (accepted && context.mounted) context.go(AppRoutes.aiProviders);
    return;
  }
  final now = DateTime.now().toUtc();
  final conversation = Conversation(
    id: newId(),
    createdAt: now,
    updatedAt: now,
    activeServerIds: {
      for (final session in ref.read(serverManagerProvider).current)
        if (session.server.enabled) session.server.id,
    },
  );
  final saved = await ref
      .read(conversationRepositoryProvider)
      .save(conversation);
  if (!context.mounted) return;
  switch (saved) {
    case Ok():
      context.go(AppRoutes.conversation(conversation.id));
    case Err(:final failure):
      showFailure(context, failure);
  }
}

Future<void> renameConversation(
  BuildContext context,
  WidgetRef ref,
  Conversation conversation,
) async {
  final title = await showDialog<String>(
    context: context,
    builder: (_) => _RenameDialog(conversation.title),
  );
  if (title == null || title.trim().isEmpty || !context.mounted) return;
  final result = await ref
      .read(conversationRepositoryProvider)
      .update(conversation.id, (c) => c.copyWith(title: title.trim()));
  if (result case Err(:final failure) when context.mounted) {
    showFailure(context, failure);
  }
}

/// Supprime après confirmation. « Annuler » la remet en place, messages compris.
Future<bool> deleteConversation(
  BuildContext context,
  WidgetRef ref,
  Conversation conversation,
) async {
  final l10n = context.l10n;
  final accepted = await confirm(
    context,
    title: l10n.chatDeleteTitle(
      conversation.title.isEmpty ? l10n.chatUntitled : conversation.title,
    ),
    body: l10n.chatDeleteBody,
    action: l10n.actionDelete,
  );
  if (!accepted || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  final conversations = ref.read(conversationRepositoryProvider);
  final messages = ref.read(messageRepositoryProvider);
  await ref.read(chatEngineProvider).close(conversation.id);
  // Relue : la fermeture a pu enregistrer une dernière réponse.
  final kept = await conversations.find(conversation.id);
  final history = await messages.readConversation(conversation.id);
  final result = await conversations.delete(conversation.id);
  if (result case Err(:final failure)) {
    if (context.mounted) showFailure(context, failure);
    return false;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.chatDeleted),
        persist: false,
        action: switch ((kept, history)) {
          (Ok(value: final kept?), Ok(value: final history)) => SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () async {
              if (await conversations.save(kept) is Ok) {
                await messages.saveAll(history);
              }
            },
          ),
          _ => null,
        },
      ),
    );
  return true;
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog(this.title);

  final String title;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _title = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.chatRename),
    content: TextField(
      controller: _title,
      autofocus: true,
      maxLength: 100,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: context.l10n.chatTitleField),
      onSubmitted: (text) => Navigator.pop(context, text),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.actionCancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _title.text),
        child: Text(context.l10n.actionSave),
      ),
    ],
  );
}
