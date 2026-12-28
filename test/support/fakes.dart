import 'dart:async';

import 'package:hubwren/app/di/domain_providers.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/chat/domain/conversation.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/permissions/domain/action_log.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';
import 'package:hubwren/features/servers/domain/server_repository.dart';
import 'package:hubwren/features/settings/domain/settings_repository.dart';

/// Tous les ports de stockage, en mémoire. Donner [failure] à l'un d'eux fait
/// échouer ses opérations.
class Fakes {
  final settings = FakeSettingsRepository();
  final secrets = FakeSecretStore();
  final servers = FakeServerRepository();
  final aiProviders = FakeAiProviderRepository();
  final conversations = FakeConversationRepository();
  final messages = FakeMessageRepository();
  final toolRules = FakeToolRuleRepository();
  final actionLog = FakeActionLogRepository();

  late final overrides = [
    settingsRepositoryProvider.overrideWithValue(settings),
    secretStoreProvider.overrideWithValue(secrets),
    serverRepositoryProvider.overrideWithValue(servers),
    aiProviderRepositoryProvider.overrideWithValue(aiProviders),
    conversationRepositoryProvider.overrideWithValue(conversations),
    messageRepositoryProvider.overrideWithValue(messages),
    toolRuleRepositoryProvider.overrideWithValue(toolRules),
    actionLogRepositoryProvider.overrideWithValue(actionLog),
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

  Stream<List<V>> watch(List<V> Function(Iterable<V> all) select) =>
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
  Stream<List<McpServer>> watchAll() => watch(
    (all) => all.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
  );

  @override
  Future<Result<McpServer?>> find(String id) => attempt(() => rows[id]);

  @override
  Future<Result<void>> save(McpServer server) => put(server.id, server);

  @override
  Future<Result<void>> delete(String id) => remove(id);
}

class FakeAiProviderRepository
    extends FakeTable<AiProviderType, AiProviderConfig>
    implements AiProviderRepository {
  @override
  Stream<List<AiProviderConfig>> watchAll() => watch((all) => all.toList());

  @override
  Future<Result<void>> save(AiProviderConfig config) =>
      put(config.type, config);

  @override
  Future<Result<void>> delete(AiProviderType type) => remove(type);
}

class FakeConversationRepository extends FakeTable<String, Conversation>
    implements ConversationRepository {
  @override
  Stream<List<Conversation>> watchAll({String search = ''}) => watch(
    (all) =>
        all
            .where((c) => c.title.toLowerCase().contains(search.toLowerCase()))
            .toList()
          ..sort(
            (a, b) => a.pinned != b.pinned
                ? (a.pinned ? -1 : 1)
                : b.updatedAt.compareTo(a.updatedAt),
          ),
  );

  @override
  Future<Result<Conversation?>> find(String id) => attempt(() => rows[id]);

  @override
  Future<Result<void>> save(Conversation conversation) =>
      put(conversation.id, conversation);

  @override
  Future<Result<void>> delete(String id) => remove(id);
}

class FakeMessageRepository extends FakeTable<String, Message>
    implements MessageRepository {
  static List<Message> _of(Iterable<Message> all, String conversationId) =>
      all.where((m) => m.conversationId == conversationId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Stream<List<Message>> watchConversation(String conversationId) =>
      watch((all) => _of(all, conversationId));

  @override
  Future<Result<List<Message>>> readConversation(String conversationId) =>
      attempt(() => _of(rows.values, conversationId));

  @override
  Future<Result<void>> save(Message message) => put(message.id, message);

  @override
  Future<Result<void>> delete(String id) => remove(id);
}

class FakeToolRuleRepository extends FakeTable<(String, String), ToolRule>
    implements ToolRuleRepository {
  @override
  Stream<List<ToolRule>> watchAll() => watch((all) => all.toList());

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
  Stream<List<ActionLogEntry>> watchRecent({int limit = 100}) => watch(
    (all) => (all.toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt)))
        .take(limit)
        .toList(),
  );

  @override
  Future<Result<void>> save(ActionLogEntry entry) => put(entry.id, entry);

  @override
  Future<Result<void>> clear() => attempt(rows.clear);
}
