import 'dart:async';

import 'package:hubwren/app/di/domain_providers.dart';
import 'package:hubwren/core/domain/connectivity.dart';
import 'package:hubwren/core/domain/device_auth.dart';
import 'package:hubwren/core/domain/fold_text.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/chat/domain/conversation.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/permissions/domain/action_log.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/domain/connection_tester.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';
import 'package:hubwren/features/servers/domain/server_auth.dart';
import 'package:hubwren/features/servers/domain/server_catalog.dart';
import 'package:hubwren/features/servers/domain/server_repository.dart';
import 'package:hubwren/features/settings/domain/settings_repository.dart';

import 'fake_llm_provider.dart';

/// Tous les ports, en mémoire et sans réseau. Donner [failure] à l'un d'eux fait
/// échouer ses opérations.
class Fakes {
  final settings = FakeSettingsRepository();
  final secrets = FakeSecretStore();
  final deviceAuth = FakeDeviceAuth();
  final servers = FakeServerRepository();
  late final aiProviders = FakeAiProviderRepository()..secrets = secrets;
  final llm = FakeLlmProvider();
  final messages = FakeMessageRepository();
  late final conversations = FakeConversationRepository()..messages = messages;
  final toolRules = FakeToolRuleRepository();
  final actionLog = FakeActionLogRepository();
  final connectivity = FakeConnectivity();
  final auth = FakeServerAuth();
  final tester = FakeConnectionTester();

  /// Connexion de chaque serveur, créée à la demande.
  final Map<String, FakeMcpClient> clients = {};
  FakeMcpClient client(String serverId) =>
      clients.putIfAbsent(serverId, FakeMcpClient.new);

  late final overrides = [
    settingsRepositoryProvider.overrideWithValue(settings),
    secretStoreProvider.overrideWithValue(secrets),
    deviceAuthProvider.overrideWithValue(deviceAuth),
    serverRepositoryProvider.overrideWithValue(servers),
    aiProviderRepositoryProvider.overrideWithValue(aiProviders),
    llmProviderFactoryProvider.overrideWithValue((_) => llm),
    conversationRepositoryProvider.overrideWithValue(conversations),
    messageRepositoryProvider.overrideWithValue(messages),
    toolRuleRepositoryProvider.overrideWithValue(toolRules),
    actionLogRepositoryProvider.overrideWithValue(actionLog),
    connectivityProvider.overrideWithValue(connectivity),
    serverAuthProvider.overrideWithValue(auth),
    connectionTesterProvider.overrideWithValue(tester),
    mcpClientFactoryProvider.overrideWithValue((id) => client(id ?? '')),
  ];
}

mixin CanFail {
  AppFailure? failure;

  Future<Result<T>> attempt<T>(T Function() action) async => switch (failure) {
    final failure? => Err(failure),
    null => Ok(action()),
  };
}

class FakeSettingsRepository with CanFail implements SettingsRepository {
  String? language;

  @override
  Future<Result<String?>> readLanguage() => attempt(() => language);

  @override
  Future<Result<void>> writeLanguage(String? code) =>
      attempt(() => language = code);

  OnboardingStage onboarding = OnboardingStage.done;

  @override
  Future<Result<OnboardingStage>> readOnboarding() => attempt(() => onboarding);

  @override
  Future<Result<void>> writeOnboarding(OnboardingStage stage) =>
      attempt(() => onboarding = stage);

  bool appLock = false;
  AppFailure? appLockFailure;

  @override
  Future<Result<bool>> readAppLock() async => switch (appLockFailure) {
    final failure? => Err(failure),
    null => await attempt(() => appLock),
  };

  @override
  Future<Result<void>> writeAppLock({required bool enabled}) =>
      attempt(() => appLock = enabled);

  int? retentionDays;

  @override
  Future<Result<int?>> readLogRetentionDays() => attempt(() => retentionDays);

  @override
  Future<Result<void>> writeLogRetentionDays(int? days) =>
      attempt(() => retentionDays = days);
}

class FakeDeviceAuth implements DeviceAuth {
  DeviceAuthOutcome outcome = DeviceAuthOutcome.granted;
  int asked = 0;

  @override
  Future<DeviceAuthOutcome> ask({
    required String title,
    required String reason,
    required String cancel,
  }) async {
    asked++;
    return outcome;
  }
}

class FakeSecretStore with CanFail implements SecretStore {
  final Map<SecretKey, Secret> values = {};

  @override
  Future<Result<Secret?>> read(SecretKey key) => attempt(() => values[key]);

  @override
  Future<Result<void>> write(SecretKey key, Secret value) =>
      attempt(() => values[key] = value);

  @override
  Future<Result<void>> delete(SecretKey key) =>
      attempt(() => values.remove(key));

  @override
  Future<Result<void>> deleteServer(String serverId) =>
      attempt(() => values.removeWhere((k, _) => k.belongsToServer(serverId)));

  @override
  Future<Result<bool>> contains(SecretKey key) =>
      attempt(() => values.containsKey(key));

  @override
  Future<Result<void>> clear() => attempt(values.clear);
}

/// Table en mémoire qui prévient ses abonnés à chaque changement.
class FakeTable<K, V> with CanFail {
  final Map<K, V> rows = {};
  final _changes = StreamController<void>.broadcast();

  Stream<T> select<T>(T Function(Iterable<V> all) select) =>
      Stream.multi((listener) {
        void emit() => listener.add(select(rows.values));
        emit();
        final changes = _changes.stream.listen((_) => emit());
        listener.onCancel = changes.cancel;
      });

  Future<Result<void>> put(K key, V value) => attempt(() {
    rows[key] = value;
    _changes.add(null);
  });

  Future<Result<void>> remove(K key) => attempt(() {
    rows.remove(key);
    _changes.add(null);
  });
}

class FakeServerRepository extends FakeTable<String, McpServer>
    implements ServerRepository {
  @override
  Stream<List<McpServer>> watchAll() => select(
    (all) => all.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
  );

  @override
  Future<Result<McpServer?>> find(String id) => attempt(() => rows[id]);

  @override
  Future<Result<void>> save(McpServer server) => put(server.id, server);

  final Map<String, ServerCatalog> catalogs = {};

  @override
  Future<Result<void>> setEnabled(String id, {required bool enabled}) =>
      put(id, rows[id]!.copyWith(enabled: enabled));

  @override
  Future<Result<void>> saveConnection(
    String id, {
    required ServerStatus status,
    required DateTime at,
    McpTransport? detectedTransport,
  }) => put(
    id,
    rows[id]!.copyWith(
      status: status,
      statusAt: at,
      detectedTransport: detectedTransport == null
          ? null
          : () => detectedTransport,
    ),
  );

  @override
  Future<Result<ServerCatalog?>> readCatalog(String id) =>
      attempt(() => catalogs[id]);

  @override
  Future<Result<void>> saveCatalog(String id, ServerCatalog catalog) =>
      attempt(() => catalogs[id] = catalog);

  @override
  Future<Result<void>> delete(String id) => remove(id);
}

class FakeAiProviderRepository
    extends FakeTable<AiProviderType, AiProviderConfig>
    implements AiProviderRepository {
  @override
  Stream<List<AiProviderConfig>> watchAll() => select((all) => all.toList());

  @override
  Future<Result<void>> save(AiProviderConfig config) =>
      put(config.type, config);

  final Map<AiProviderType, ModelCatalog> catalogs = {};

  @override
  Future<Result<AiProviderConfig?>> find(AiProviderType type) =>
      attempt(() => rows[type]);

  @override
  Future<Result<ModelCatalog?>> readCatalog(AiProviderType type) =>
      attempt(() => catalogs[type]);

  @override
  Future<Result<void>> saveCatalog(
    AiProviderType type,
    ModelCatalog? catalog,
  ) => attempt(
    () => catalog == null ? catalogs.remove(type) : catalogs[type] = catalog,
  );

  /// Comme la vraie, efface aussi la clé si [secrets] est donné.
  FakeSecretStore? secrets;

  @override
  Future<Result<void>> delete(AiProviderType type) {
    catalogs.remove(type);
    secrets?.values.remove(SecretKey.aiKey(type.name));
    return remove(type);
  }
}

class FakeConversationRepository extends FakeTable<String, Conversation>
    implements ConversationRepository {
  /// Pour les extraits et les suppressions en cascade.
  FakeMessageRepository? messages;

  @override
  Stream<List<ConversationSummary>> watchAll({
    String search = '',
    int? limit,
  }) => select(
    (all) => [
      for (final c
          in (all
                  .where((c) => foldText(c.title).contains(foldText(search)))
                  .toList()
                ..sort(
                  (a, b) => a.pinned != b.pinned
                      ? (a.pinned ? -1 : 1)
                      : b.updatedAt.compareTo(a.updatedAt),
                ))
              .take(limit ?? 1 << 30))
        ConversationSummary(
          c,
          excerpt:
              messages?.rows.values
                  .where((m) => m.conversationId == c.id)
                  .lastOrNull
                  ?.text ??
              '',
        ),
    ],
  );

  @override
  Stream<Conversation?> watch(String id) => select((_) => rows[id]);

  @override
  Future<Result<Conversation?>> find(String id) => attempt(() => rows[id]);

  @override
  Future<Result<void>> save(Conversation conversation) =>
      put(conversation.id, conversation);

  @override
  Future<Result<void>> update(
    String id,
    Conversation Function(Conversation conversation) change,
  ) async => switch (rows[id]) {
    final found? => put(id, change(found)),
    null => const Ok(null),
  };

  @override
  Future<Result<void>> delete(String id) {
    messages?.rows.removeWhere((_, m) => m.conversationId == id);
    return remove(id);
  }

  @override
  Future<Result<void>> deleteIfBlank(String id) async {
    final found = rows[id];
    final used =
        messages?.rows.values.any((m) => m.conversationId == id) ?? false;
    return found == null || used || found.title != '' || found.draft != ''
        ? const Ok(null)
        : remove(id);
  }
}

class FakeMessageRepository extends FakeTable<String, Message>
    implements MessageRepository {
  int recovered = 0;

  static List<Message> _of(Iterable<Message> all, String conversationId) =>
      all.where((m) => m.conversationId == conversationId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Stream<List<Message>> watchConversation(
    String conversationId, {
    int? limit,
  }) => select((all) {
    final found = _of(all, conversationId);
    return limit == null || found.length <= limit
        ? found
        : found.sublist(found.length - limit);
  });

  @override
  Future<Result<List<Message>>> readConversation(String conversationId) =>
      attempt(() => _of(rows.values, conversationId));

  @override
  Future<Result<void>> save(Message message) => put(message.id, message);

  @override
  Future<Result<void>> saveAll(List<Message> messages) async {
    for (final message in messages) {
      final result = await save(message);
      if (result is Err) return result;
    }
    return const Ok(null);
  }

  @override
  Future<Result<void>> recover() => attempt(() => recovered++);

  @override
  Future<Result<void>> delete(String id) => remove(id);
}

class FakeToolRuleRepository extends FakeTable<(String, String), ToolRule>
    implements ToolRuleRepository {
  @override
  Stream<List<ToolRule>> watchAll() => select((all) => all.toList());

  @override
  Future<Result<ToolRule?>> find(String serverId, String toolName) =>
      attempt(() => rows[(serverId, toolName)]);

  @override
  Future<Result<void>> save(ToolRule rule) =>
      put((rule.serverId, rule.toolName), rule);

  @override
  Future<Result<void>> delete(String serverId, String toolName) =>
      remove((serverId, toolName));
}

class FakeActionLogRepository extends FakeTable<String, ActionLogEntry>
    implements ActionLogRepository {
  @override
  Stream<List<ActionLogEntry>> watch({
    ActionLogFilter filter = const ActionLogFilter(),
    int limit = 100,
  }) => select(
    (all) =>
        (all
                .where(
                  (e) =>
                      e.toolName.contains(filter.tool) &&
                      (filter.serverId ?? e.serverId) == e.serverId &&
                      (filter.states.isEmpty ||
                          filter.states.contains(e.state)),
                )
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt)))
            .take(limit)
            .toList(),
  );

  /// Tous les états enregistrés, dans l'ordre.
  final List<ToolCallState> states = [];

  @override
  Future<Result<void>> save(ActionLogEntry entry) {
    if (failure == null) states.add(entry.state);
    return put(entry.id, entry);
  }

  @override
  Future<Result<void>> recover() => attempt(() {});

  @override
  Future<Result<void>> deleteBefore(DateTime date) =>
      attempt(() => rows.removeWhere((_, e) => e.startedAt.isBefore(date)));

  @override
  Future<Result<void>> clear() async {
    for (final id in [...rows.keys]) {
      final result = await remove(id);
      if (result is Err) return result;
    }
    return const Ok(null);
  }
}

class FakeConnectivity implements Connectivity {
  bool network = true;
  final _changes = StreamController<bool>.broadcast();

  @override
  Future<bool> hasNetwork() async => network;

  @override
  Stream<bool> get changes => _changes.stream;

  void set({required bool network}) {
    this.network = network;
    _changes.add(network);
  }
}

class FakeServerAuth implements ServerAuth {
  final Set<String> signedIn = {};
  final Map<String, String> clientIds = {};
  final List<Set<String>> attempts = [];

  /// Réponses successives de [signIn], puis des succès.
  final List<Result<void>> answers = [];

  /// Retient [signIn] jusqu'à l'annulation.
  bool waits = false;

  @override
  Future<Result<void>> signIn(
    String serverId,
    Uri url, {
    Set<String> trustedHosts = const {},
    Future<void>? cancel,
  }) async {
    attempts.add({...trustedHosts});
    if (waits) {
      await cancel;
      return const Err(Cancelled());
    }
    final answer = answers.isEmpty ? const Ok(null) : answers.removeAt(0);
    if (answer is Ok) signedIn.add(serverId);
    return answer;
  }

  @override
  Future<Result<void>> signOut(String serverId) async {
    signedIn.remove(serverId);
    return const Ok(null);
  }

  @override
  Future<Result<bool>> isSignedIn(String serverId) async =>
      Ok(signedIn.contains(serverId));

  @override
  Future<Result<String?>> readClientId(String serverId) async =>
      Ok(clientIds[serverId]);

  @override
  Future<Result<void>> saveClientId(
    String serverId,
    String clientId, {
    String? clientSecret,
  }) async {
    clientIds[serverId] = clientId;
    return const Ok(null);
  }

  @override
  Uri get redirectUri => Uri.parse('http://127.0.0.1:1/oauth/callback');
}

class FakeConnectionTester implements ConnectionTester {
  List<TestEvent> events = const [];
  final List<McpEndpoint> endpoints = [];

  @override
  Stream<TestEvent> run(McpEndpoint endpoint, {String? serverId}) {
    endpoints.add(endpoint);
    return Stream.fromIterable(events);
  }
}

/// Serveur MCP simulé, réglable en cours de test.
class FakeMcpClient implements McpClient {
  final List<McpEndpoint> connections = [];
  final _events = StreamController<McpEvent>.broadcast(sync: true);

  /// Échec de la prochaine connexion et des suivantes.
  AppFailure? connectFailure;

  /// Échec de la lecture des outils.
  AppFailure? listFailure;

  /// Retient la connexion tant qu'il n'est pas terminé.
  Completer<void>? gate;
  int closed = 0;
  int listed = 0;

  List<McpTool> tools = const [
    McpTool(
      name: 'echo',
      description: 'Renvoie le texte reçu.',
      inputSchema: {
        'type': 'object',
        'properties': {
          'text': {'type': 'string', 'description': 'Texte à renvoyer'},
        },
        'required': ['text'],
      },
      readOnlyHint: true,
    ),
    McpTool(
      name: 'create_note',
      title: 'Créer une note',
      inputSchema: {'type': 'object'},
    ),
  ];
  List<McpResource>? resources = const [
    McpResource(uri: 'test://welcome', name: 'Bienvenue'),
  ];
  List<McpPrompt>? prompts = const [
    McpPrompt(
      name: 'summarize',
      arguments: [McpPromptArgument(name: 'topic', isRequired: true)],
    ),
  ];
  Result<List<McpResourceContent>> content = const Ok([
    McpResourceContent(uri: 'test://welcome', text: 'Bonjour'),
  ]);

  void emit(McpEvent event) => _events.add(event);

  @override
  Stream<McpEvent> get events => _events.stream;

  @override
  Future<Result<McpServerInfo>> connect(McpEndpoint endpoint) async {
    connections.add(endpoint);
    await gate?.future;
    if (connectFailure case final failure?) return Err(failure);
    return Ok(
      McpServerInfo(
        name: 'faux',
        version: '1',
        protocolVersion: '2026-07-28',
        transport: endpoint.transport ?? McpTransport.streamableHttp,
        capabilities: {
          'tools': const <String, Object?>{},
          if (resources != null) 'resources': const <String, Object?>{},
          if (prompts != null) 'prompts': const <String, Object?>{},
        },
      ),
    );
  }

  @override
  Future<Result<List<McpTool>>> listTools() async {
    listed++;
    if (listFailure case final failure?) return Err(failure);
    return Ok(tools);
  }

  @override
  Future<Result<List<McpResource>>> listResources() async => Ok(resources!);

  @override
  Future<Result<List<McpResourceTemplate>>> listResourceTemplates() async =>
      const Err(McpServerError(-32601));

  @override
  Future<Result<List<McpPrompt>>> listPrompts() async => Ok(prompts!);

  @override
  Future<Result<List<McpResourceContent>>> readResource(String uri) async =>
      content;

  @override
  Future<Result<List<McpPromptMessage>>> getPrompt(
    String name, {
    Map<String, String> arguments = const {},
  }) async =>
      Ok([McpPromptMessage(fromUser: true, text: 'Résume : $arguments')]);

  @override
  Future<Result<McpToolResult>> callTool(
    String name,
    Map<String, Object?> arguments, {
    Duration timeout = const Duration(seconds: 60),
    Future<void>? cancel,
  }) async {
    calls.add((name, arguments));
    if (hangs) {
      await cancel;
      return const Err(Cancelled());
    }
    return callResult;
  }

  final List<(String, Map<String, Object?>)> calls = [];

  /// L'outil ne répond pas avant l'annulation.
  bool hangs = false;
  Result<McpToolResult> callResult = textResult('fait');

  static Result<McpToolResult> textResult(
    String text, {
    bool isError = false,
  }) => Ok(
    McpToolResult(
      text: text,
      isError: isError,
      raw: {
        'content': [
          {'type': 'text', 'text': text},
        ],
      },
    ),
  );

  @override
  Future<void> close() async => closed++;
}
