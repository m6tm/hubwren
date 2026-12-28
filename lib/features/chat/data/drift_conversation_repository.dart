import 'package:drift/drift.dart';

import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/conversation.dart';

class DriftConversationRepository implements ConversationRepository {
  const DriftConversationRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Conversation>> watchAll({String search = ''}) {
    final query = _withServers()
      ..orderBy([
        OrderingTerm.desc(_db.conversations.pinned),
        OrderingTerm.desc(_db.conversations.updatedAt),
        OrderingTerm(expression: _db.conversations.id),
      ]);
    if (search.isNotEmpty) {
      // `instr` et non `LIKE` : « % » et « _ » restent de simples caractères.
      query.where(
        FunctionCallExpression<int>('instr', [
          _db.conversations.title.lower(),
          Variable(search).lower(),
        ]).isBiggerThanValue(0),
      );
    }
    return query.watch().map(_group).guarded();
  }

  @override
  Future<Result<Conversation?>> find(String id) => guardDatabase(() async {
    final query = _withServers()..where(_db.conversations.id.equals(id));
    return _group(await query.get()).firstOrNull;
  });

  @override
  Future<Result<void>> save(Conversation conversation) => guardDatabase(
    () => _db.transaction(() async {
      await _db
          .into(_db.conversations)
          .insertOnConflictUpdate(
            ConversationRow(
              id: conversation.id,
              title: conversation.title,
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
    }),
  );

  @override
  Future<Result<void>> delete(String id) => guardDatabase(
    () => (_db.delete(_db.conversations)..where((t) => t.id.equals(id))).go(),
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
      for (final row in conversations.values)
        Conversation(
          id: row.id,
          title: row.title,
          provider: row.provider,
          model: row.model,
          activeServerIds: servers[row.id]!,
          pinned: row.pinned,
          draft: row.draft,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
        ),
    ];
  }
}
