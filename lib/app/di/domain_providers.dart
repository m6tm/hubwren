import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/secret.dart';
import '../../core/domain/secret_store.dart';
import '../../core/storage/device_secret_store.dart';
import '../../features/ai_providers/data/claude_provider.dart';
import '../../features/ai_providers/data/drift_ai_provider_repository.dart';
import '../../features/ai_providers/domain/ai_provider_config.dart';
import '../../features/ai_providers/domain/llm_provider.dart';
import '../../features/chat/data/drift_conversation_repository.dart';
import '../../features/chat/data/drift_message_repository.dart';
import '../../features/chat/domain/conversation.dart';
import '../../features/chat/domain/message.dart';
import '../../features/permissions/data/drift_action_log_repository.dart';
import '../../features/permissions/data/drift_tool_rule_repository.dart';
import '../../features/permissions/domain/action_log.dart';
import '../../features/permissions/domain/tool_rule.dart';
import '../../features/servers/data/drift_server_repository.dart';
import '../../features/servers/data/mcp_dart_client.dart';
import '../../features/servers/domain/mcp_client.dart';
import '../../features/servers/domain/server_repository.dart';
import '../../features/settings/data/drift_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import 'data_providers.dart';

// Les ports du domaine, reliés à leur implémentation. C'est ce que lisent les
// écrans, et ce que les tests remplacent (voir `test/support/fakes.dart`).

final secretStoreProvider = Provider<SecretStore>(
  (ref) => const DeviceSecretStore(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final serverRepositoryProvider = Provider<ServerRepository>(
  (ref) => DriftServerRepository(
    ref.watch(databaseProvider),
    ref.watch(secretStoreProvider),
  ),
);

final aiProviderRepositoryProvider = Provider<AiProviderRepository>(
  (ref) => DriftAiProviderRepository(
    ref.watch(databaseProvider),
    ref.watch(secretStoreProvider),
  ),
);

final conversationRepositoryProvider = Provider<ConversationRepository>(
  (ref) => DriftConversationRepository(ref.watch(databaseProvider)),
);

final messageRepositoryProvider = Provider<MessageRepository>(
  (ref) => DriftMessageRepository(ref.watch(databaseProvider)),
);

final toolRuleRepositoryProvider = Provider<ToolRuleRepository>(
  (ref) => DriftToolRuleRepository(ref.watch(databaseProvider)),
);

final actionLogRepositoryProvider = Provider<ActionLogRepository>(
  (ref) => DriftActionLogRepository(ref.watch(databaseProvider)),
);

/// La connexion d'un serveur, fermée avec l'app. La connexion OAuth s'y
/// ajoutera avec HUB-30 et 31.
final mcpClientProvider = Provider.family<McpClient, String>((ref, serverId) {
  final createHttpClient = ref.watch(httpClientFactoryProvider);
  final client = McpDartClient(
    // Un outil peut être lent : le SDK applique ses propres délais.
    httpClient: () => createHttpClient(responseTimeout: null),
  );
  ref.onDispose(client.close);
  return client;
});

/// Rend `null` pour un fournisseur dont l'adaptateur n'existe pas encore.
typedef LlmProviderFactory = LlmProvider? Function(
  AiProviderConfig config,
  Secret apiKey,
);

final llmProviderFactoryProvider = Provider<LlmProviderFactory>((ref) {
  final client = ref.watch(httpClientFactoryProvider)(responseTimeout: null);
  ref.onDispose(client.close);
  return (config, apiKey) => switch (config.type) {
    AiProviderType.claude => ClaudeProvider(
      apiKey: apiKey,
      client: client,
      model: config.defaultModel,
    ),
    AiProviderType.openai || AiProviderType.gemini => null,
  };
});
