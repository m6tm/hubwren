import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/domain/fold_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/conversation.dart';

class DriftConversationRepository implements ConversationRepository {
  const DriftConversationRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<ConversationSummary>> watchAll({String search = '', int? limit}) {
    final sought = foldText(search);
    // `instr` et non `LIKE` : « % » et « _ » restent de simples caractères.
    final excerpt = sought.isEmpty
        ? '''
          SELECT substr(json_extract(m.content, '\$.text'), 1, 160)
          FROM messages m
          WHERE m.conversation_id = c.id AND m.search_text <> ''
          ORDER BY m.created_at DESC, m.rowid DESC LIMIT 1'''
        : '''
          SELECT substr(json_extract(m.content, '\$.text'),
                        max(1, instr(m.search_text, ?1) - 30), 160)
          FROM messages m
          WHERE m.conversation_id = c.id AND instr(m.search_text, ?1) > 0
          ORDER BY m.created_at DESC, m.rowid DESC LIMIT 1''';
    return _db
        .customSelect(
          '''
          SELECT c.*, ($excerpt) AS excerpt,
            (SELECT json_group_array(s.server_id)
             FROM conversation_servers s WHERE s.conversation_id = c.id)
              AS server_ids
          FROM conversations c
          ${sought.isEmpty ? '' : 'WHERE instr(c.search_title, ?1) > 0 OR excerpt IS NOT NULL'}
          ORDER BY c.pinned DESC, c.updated_at DESC, c.id
          ${limit == null ? '' : 'LIMIT $limit'}''',
          variables: [if (sought.isNotEmpty) Variable(sought)],
          readsFrom: {_db.conversations, _db.conversationServers, _db.messages},
        )
        .map(
          (row) => ConversationSummary(
            _fromRow(
              _db.conversations.map(row.data),
              (jsonDecode(row.read<String>('server_ids')) as List<Object?>)
                  .cast<String>()
                  .toSet(),
            ),
            excerpt: row.readNullable<String>('excerpt') ?? '',
          ),
        )
        .watch()
        .guarded();
  }

  @override
  Stream<Conversation?> watch(String id) =>
      (_withServers()..where(_db.conversations.id.equals(id)))
          .watch()
          .map((rows) => _group(rows).firstOrNull)
          .guarded();

  @override
  Future<Result<Conversation?>> find(String id) => guardDatabase(() async {
    final query = _withServers()..where(_db.conversations.id.equals(id));
    return _group(await query.get()).firstOrNull;
  });

  @override
  Future<Result<void>> save(Conversation conversation) =>
      guardDatabase(() => _put(conversation));

  @override
  Future<Result<void>> update(
    String id,
    Conversation Function(Conversation conversation) change,
  ) => guardDatabase(
    () => _db.transaction(() async {
      final query = _withServers()..where(_db.conversations.id.equals(id));
      final current = _group(await query.get()).firstOrNull;
      if (current != null) await _put(change(current));
    }),
  );

  Future<void> _put(Conversation conversation) => _db.transaction(() async {
    await _db
        .into(_db.conversations)
        .insertOnConflictUpdate(
          ConversationRow(
            id: conversation.id,
            title: conversation.title,
            searchTitle: foldText(conversation.title),
            provider: conversation.provider,
            model: conversation.model,
            pinned: conversation.pinned,
            draft: conversation.draft,
            createdAt: conversation.createdAt,
            updatedAt: conversation.updatedAt,
          ).toCompanion(false),
        );
    await (_db.delete(
      _db.conversationServers,
    )..where((t) => t.conversationId.equals(conversation.id))).go();
    for (final serverId in conversation.activeServerIds) {
      await _db
          .into(_db.conversationServers)
          .insert(
            ConversationServerRow(
              conversationId: conversation.id,
              serverId: serverId,
            ),
          );
    }
  });

  @override
  Future<Result<void>> delete(String id) => guardDatabase(
    () => (_db.delete(_db.conversations)..where((t) => t.id.equals(id))).go(),
  );

  @override
  Future<Result<void>> deleteIfBlank(String id) => guardDatabase(
    () => _db.customUpdate(
      "DELETE FROM conversations WHERE id = ?1 AND draft = '' AND title = '' "
      'AND NOT EXISTS (SELECT 1 FROM messages WHERE conversation_id = ?1)',
      variables: [Variable(id)],
      updates: {_db.conversations},
      updateKind: UpdateKind.delete,
    ),
  );

  JoinedSelectStatement<HasResultSet, dynamic> _withServers() =>
      _db.select(_db.conversations).join([
        leftOuterJoin(
          _db.conversationServers,
          _db.conversationServers.conversationId.equalsExp(
            _db.conversations.id,
          ),
        ),
      ]);

  /// Une ligne par serveur actif : on les réunit par conversation.
  List<Conversation> _group(List<TypedResult> rows) {
    final conversations = <String, ConversationRow>{};
    final servers = <String, Set<String>>{};
    for (final row in rows) {
      final conversation = row.readTable(_db.conversations);
      conversations[conversation.id] = conversation;
      final link = row.readTableOrNull(_db.conversationServers);
      servers.putIfAbsent(conversation.id, () => {}).addAll([?link?.serverId]);
    }
    return [
      for (final row in conversations.values) _fromRow(row, servers[row.id]!),
    ];
  }

  static Conversation _fromRow(ConversationRow row, Set<String> servers) =>
      Conversation(
        id: row.id,
        title: row.title,
        provider: row.provider,
        model: row.model,
        activeServerIds: servers,
        pinned: row.pinned,
        draft: row.draft,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );
}
