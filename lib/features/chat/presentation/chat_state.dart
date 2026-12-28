import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/domain_providers.dart';
import '../../ai_providers/domain/ai_accounts.dart';
import '../../ai_providers/presentation/ai_state.dart';
import '../domain/chat_engine.dart';
import '../domain/conversation.dart';
import '../domain/message.dart';

final conversationsProvider = StreamProvider.autoDispose
    .family<List<ConversationSummary>, ({String search, int limit})>(
      retry: (_, _) => null,
      (ref, query) => ref
          .watch(conversationRepositoryProvider)
          .watchAll(search: query.search, limit: query.limit),
    );

final conversationProvider = StreamProvider.autoDispose
    .family<Conversation?, String>(
      retry: (_, _) => null,
      (ref, id) => ref.watch(conversationRepositoryProvider).watch(id),
    );

final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, ({String id, int limit})>(
      retry: (_, _) => null,
      (ref, query) => ref
          .watch(messageRepositoryProvider)
          .watchConversation(query.id, limit: query.limit),
    );

final turnProvider = StreamProvider.autoDispose.family<Turn, String>(
  (ref, id) => ref.watch(chatEngineProvider).watch(id),
);

/// Modèle qui répondra au prochain message, `null` pendant le chargement.
final modelChoiceProvider = Provider.autoDispose.family<ModelChoice?, String>((
  ref,
  id,
) {
  final conversation = ref.watch(conversationProvider(id)).value;
  final configs = ref.watch(aiConfigsProvider).value;
  if (conversation == null || configs == null) return null;
  return ModelChoice.resolve(
    configs: configs.values.toList(),
    catalogOf: (type) => ref.watch(modelCatalogProvider(type)).value,
    provider: conversation.provider,
    model: conversation.model,
  );
});
