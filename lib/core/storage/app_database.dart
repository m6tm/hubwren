import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/ai_providers/domain/ai_provider_config.dart';
import '../../features/chat/domain/message.dart';
import '../../features/permissions/domain/action_log.dart';
import '../../features/permissions/domain/tool_rule.dart';
import '../../features/servers/domain/mcp_client.dart';
import '../../features/servers/domain/mcp_server.dart';

part 'app_database.g.dart';

// Aucune colonne ne reçoit de secret (SEC-1) : ils sont dans le coffre.
//
// Enregistrer une ligne avec `toCompanion(false)` : sans cela, drift ignore les
// champs `null` et garde l'ancienne valeur.
//
// Après un changement de schéma, suivre « Changer la base » dans
// docs/ARCHITECTURE.md.

@DataClassName('ServerRow')
class Servers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get url => text()();
  TextColumn get transport => textEnum<McpTransport>().nullable()();
  TextColumn get detectedTransport => textEnum<McpTransport>().nullable()();
  BoolColumn get isGateway => boolean()();
  TextColumn get headers => text().map(const JsonObjectConverter())();
  TextColumn get secretHeaderNames => text().map(const JsonListConverter())();
  BoolColumn get enabled => boolean()();
  TextColumn get status => textEnum<ServerStatus>()();
  IntColumn get statusAt => integer().map(const TimeConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Dernier contenu connu d'un serveur, à part pour ne pas alourdir la liste.
@DataClassName('ServerCatalogRow')
class ServerCatalogs extends Table {
  TextColumn get serverId =>
      text().references(Servers, #id, onDelete: KeyAction.cascade)();
  TextColumn get content => text().map(const JsonObjectConverter())();

  @override
  Set<Column> get primaryKey => {serverId};
}

@DataClassName('AiProviderRow')
class AiProviders extends Table {
  TextColumn get type => textEnum<AiProviderType>()();
  TextColumn get defaultModel => text()();
  IntColumn get lastTestedAt =>
      integer().map(const TimeConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {type};
}

/// Dernière liste de modèles lue chez un fournisseur.
@DataClassName('ModelCatalogRow')
class ModelCatalogs extends Table {
  TextColumn get type => textEnum<AiProviderType>().references(
    AiProviders,
    #type,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get content => text().map(const JsonObjectConverter())();
  IntColumn get fetchedAt => integer().map(const TimeConverter())();

  @override
  Set<Column> get primaryKey => {type};
}

@DataClassName('ConversationRow')
@TableIndex(name: 'conversations_title', columns: {#title})
@TableIndex(name: 'conversations_updated', columns: {#updatedAt})
class Conversations extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get provider => textEnum<AiProviderType>().nullable()();
  TextColumn get model => text().nullable()();
  BoolColumn get pinned => boolean()();
  TextColumn get draft => text()();
  IntColumn get createdAt => integer().map(const TimeConverter())();
  IntColumn get updatedAt => integer().map(const TimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Serveurs actifs d'une conversation.
@DataClassName('ConversationServerRow')
class ConversationServers extends Table {
  TextColumn get conversationId =>
      text().references(Conversations, #id, onDelete: KeyAction.cascade)();
  TextColumn get serverId =>
      text().references(Servers, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {conversationId, serverId};
}

@DataClassName('MessageRow')
@TableIndex(
  name: 'messages_conversation',
  columns: {#conversationId, #createdAt},
)
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get conversationId =>
      text().references(Conversations, #id, onDelete: KeyAction.cascade)();
  TextColumn get role => textEnum<MessageRole>()();
  TextColumn get status => textEnum<MessageStatus>()();

  /// Texte, appels d'outils et résultats, dans un JSON versionné.
  TextColumn get content => text().map(const JsonObjectConverter())();
  IntColumn get createdAt => integer().map(const TimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ToolRuleRow')
class ToolRules extends Table {
  TextColumn get serverId =>
      text().references(Servers, #id, onDelete: KeyAction.cascade)();
  TextColumn get toolName => text()();
  TextColumn get decision => textEnum<ToolDecision>()();
  TextColumn get toolFingerprint => text().nullable()();
  BoolColumn get invalidated => boolean()();
  IntColumn get createdAt => integer().map(const TimeConverter())();

  @override
  Set<Column> get primaryKey => {serverId, toolName};
}

/// Sans lien vers `servers` : le journal survit à la suppression du serveur.
@DataClassName('ActionLogRow')
@TableIndex(name: 'action_log_started', columns: {#startedAt})
class ActionLog extends Table {
  TextColumn get id => text()();
  TextColumn get serverId => text()();
  TextColumn get serverName => text()();
  TextColumn get toolName => text()();
  TextColumn get arguments => text().map(const JsonObjectConverter())();
  TextColumn get origin => textEnum<ActionOrigin>()();
  TextColumn get state => textEnum<ToolCallState>()();
  TextColumn get result => text().nullable()();
  IntColumn get startedAt => integer().map(const TimeConverter())();
  IntColumn get durationMs => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {name};
}

@DriftDatabase(
  tables: [
    Servers,
    ServerCatalogs,
    AiProviders,
    ModelCatalogs,
    Conversations,
    ConversationServers,
    Messages,
    ToolRules,
    ActionLog,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Base du téléphone, ouverte hors du thread d'interface.
  AppDatabase.onDevice()
    : super(
        driftDatabase(
          name: 'hubwren',
          native: const DriftNativeOptions(
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
      );

  @override
  int get schemaVersion => 3;

  /// `steps[n]` fait passer la base de la version n - 1 à n. En SQL, pour
  /// qu'une étape ne change pas quand les tables évoluent ensuite.
  Map<int, Future<void> Function(Migrator m)> get steps => {
    2: (_) async {
      await customStatement(
        'ALTER TABLE servers ADD COLUMN detected_transport TEXT NULL',
      );
      await customStatement(
        'CREATE TABLE server_catalogs ('
        'server_id TEXT NOT NULL REFERENCES servers (id) ON DELETE CASCADE, '
        'content TEXT NOT NULL, '
        'PRIMARY KEY (server_id))',
      );
    },
    3: (_) => customStatement(
      'CREATE TABLE model_catalogs ('
      'type TEXT NOT NULL REFERENCES ai_providers (type) ON DELETE CASCADE, '
      'content TEXT NOT NULL, '
      'fetched_at INTEGER NOT NULL, '
      'PRIMARY KEY (type))',
    ),
  };

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from > to) throw StateError('Base plus récente que l’app');
      await transaction(() async {
        for (var version = from + 1; version <= to; version++) {
          await steps[version]!(m);
        }
      });
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}

/// Date UTC, à la microseconde.
class TimeConverter extends TypeConverter<DateTime, int> {
  const TimeConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMicrosecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.microsecondsSinceEpoch;
}

class JsonObjectConverter extends TypeConverter<Map<String, Object?>, String> {
  const JsonObjectConverter();

  @override
  Map<String, Object?> fromSql(String fromDb) =>
      jsonDecode(fromDb) as Map<String, Object?>;

  @override
  String toSql(Map<String, Object?> value) => jsonEncode(value);
}

class JsonListConverter extends TypeConverter<List<String>, String> {
  const JsonListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<Object?>).cast();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}
