import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/domain/connectivity.dart';
import '../../core/domain/device_auth.dart';
import '../../core/domain/secret.dart';
import '../../core/domain/secret_store.dart';
import '../../core/errors/result.dart';
import '../../core/l10n/l10n.dart';
import '../../core/network/device_connectivity.dart';
import '../../core/security/local_device_auth.dart';
import '../../core/storage/device_secret_store.dart';
import '../../features/ai_providers/data/claude_provider.dart';
import '../../features/ai_providers/data/drift_ai_provider_repository.dart';
import '../../features/ai_providers/data/gemini_provider.dart';
import '../../features/ai_providers/data/openai_provider.dart';
import '../../features/ai_providers/domain/ai_accounts.dart';
import '../../features/ai_providers/domain/ai_provider_config.dart';
import '../../features/ai_providers/domain/llm_provider.dart';
import '../../features/ai_providers/domain/retrying_provider.dart';
import '../../features/chat/data/drift_conversation_repository.dart';
import '../../features/chat/data/drift_message_repository.dart';
import '../../features/chat/domain/chat_engine.dart';
import '../../features/chat/domain/conversation.dart';
import '../../features/chat/domain/message.dart';
import '../../features/permissions/data/drift_action_log_repository.dart';
import '../../features/permissions/data/drift_tool_rule_repository.dart';
import '../../features/permissions/domain/action_log.dart';
import '../../features/permissions/domain/tool_executor.dart';
import '../../features/permissions/domain/tool_policy.dart';
import '../../features/permissions/domain/tool_rule.dart';
import '../../features/servers/data/drift_server_repository.dart';
import '../../features/servers/data/io_connection_tester.dart';
import '../../features/servers/data/mcp_dart_client.dart';
import '../../features/servers/data/oauth/loopback_authorizer.dart';
import '../../features/servers/data/oauth/mcp_oauth.dart';
import '../../features/servers/domain/connection_tester.dart';
import '../../features/servers/domain/mcp_client.dart';
import '../../features/servers/domain/server_auth.dart';
import '../../features/servers/domain/server_manager.dart';
import '../../features/servers/domain/server_repository.dart';
import '../../features/settings/data/drift_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/settings/presentation/locale_controller.dart';
import 'data_providers.dart';

// Les ports du domaine, reliés à leur implémentation. C'est ce que lisent les
// écrans, et ce que les tests remplacent (voir `test/support/fakes.dart`).

final secretStoreProvider = Provider<SecretStore>(
  (ref) => const DeviceSecretStore(),
);

final deviceAuthProvider = Provider<DeviceAuth>((ref) => LocalDeviceAuth());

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

final connectivityProvider = Provider<Connectivity>(
  (ref) => DeviceConnectivity(),
);

final _oauthProvider = Provider<McpOAuth>(
  (ref) => McpOAuth(
    secrets: ref.watch(secretStoreProvider),
    httpClient: ref.watch(httpClientFactoryProvider).call,
    authorizer: LoopbackAuthorizer(
      doneMessage: () => l10nFor(ref.read(localeProvider)).signInReturnMessage,
    ),
  ),
);

final serverAuthProvider = Provider<ServerAuth>(
  (ref) => ref.watch(_oauthProvider),
);

/// Crée la connexion d'un serveur, `null` s'il n'est pas encore enregistré.
/// Qui la demande la ferme.
final mcpClientFactoryProvider = Provider<McpClient Function(String? serverId)>(
  (ref) {
    final createHttpClient = ref.watch(httpClientFactoryProvider);
    final oauth = ref.watch(_oauthProvider);
    return (serverId) => McpDartClient(
      httpClient: (url) {
        // Un outil peut être lent : le SDK applique ses propres délais.
        final client = createHttpClient(responseTimeout: null);
        return serverId == null
            ? client
            : OAuthHttpClient(
                inner: client,
                auth: oauth,
                serverId: serverId,
                serverUrl: url,
              );
      },
    );
  },
);

final connectionTesterProvider = Provider<ConnectionTester>(
  (ref) => IoConnectionTester(ref.watch(mcpClientFactoryProvider)),
);

/// Connexions de tous les serveurs activés, ouvertes au démarrage de l'app.
final serverManagerProvider = Provider<ServerManager>((ref) {
  final manager = ServerManager(
    servers: ref.watch(serverRepositoryProvider),
    secrets: ref.watch(secretStoreProvider),
    connectivity: ref.watch(connectivityProvider),
    createClient: ref.watch(mcpClientFactoryProvider),
  );
  ref.onDispose(manager.close);
  return manager..start();
});

typedef LlmProviderFactory = LlmProvider Function(AiProviderType type);

/// La clé est relue dans le coffre à chaque demande.
final llmProviderFactoryProvider = Provider<LlmProviderFactory>((ref) {
  final client = ref.watch(httpClientFactoryProvider)(responseTimeout: null);
  ref.onDispose(client.close);
  final secrets = ref.watch(secretStoreProvider);
  return (type) {
    Future<Result<Secret?>> readKey() =>
        secrets.read(SecretKey.aiKey(type.name));
    return RetryingLlmProvider(switch (type) {
      AiProviderType.claude => ClaudeProvider(readKey: readKey, client: client),
      AiProviderType.openai => OpenAiProvider(readKey: readKey, client: client),
      AiProviderType.gemini => GeminiProvider(readKey: readKey, client: client),
    });
  };
});

final aiAccountsProvider = Provider<AiAccounts>(
  (ref) => AiAccounts(
    repository: ref.watch(aiProviderRepositoryProvider),
    secrets: ref.watch(secretStoreProvider),
    provider: ref.watch(llmProviderFactoryProvider),
  ),
);

final toolPolicyProvider = Provider<ToolPolicy>(
  (ref) => ToolPolicy(ref.watch(toolRuleRepositoryProvider)),
);

/// Seul chemin vers l'exécution d'un outil.
final toolExecutorProvider = Provider<ToolExecutor>(
  (ref) => ToolExecutor(
    servers: ref.watch(serverManagerProvider),
    policy: ref.watch(toolPolicyProvider),
    log: ref.watch(actionLogRepositoryProvider),
  ),
);

final chatEngineProvider = Provider<ChatEngine>((ref) {
  final engine = ChatEngine(
    conversations: ref.watch(conversationRepositoryProvider),
    messages: ref.watch(messageRepositoryProvider),
    aiProviders: ref.watch(aiProviderRepositoryProvider),
    provider: ref.watch(llmProviderFactoryProvider),
    servers: ref.watch(serverManagerProvider),
    executor: ref.watch(toolExecutorProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});
