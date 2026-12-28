import 'package:drift/drift.dart';

import '../../../core/domain/fold_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/message.dart';
import 'message_content.dart';

class DriftMessageRepository implements MessageRepository {
  const DriftMessageRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Message>> watchConversation(String conversationId, {int? limit}) {
    if (limit == null) return _select(conversationId).watch().guarded();
    return _select(
      conversationId,
      newestFirst: true,
      limit: limit,
    ).watch().map((rows) => rows.reversed.toList()).guarded();
  }

  @override
  Future<Result<List<Message>>> readConversation(String conversationId) =>
      guardDatabase(() => _select(conversationId).get());

  @override
  Future<Result<void>> save(Message message) =>
      guardDatabase(() => _put(message));

  @override
  Future<Result<void>> saveAll(List<Message> messages) => guardDatabase(
    () => _db.transaction(() async {
      for (final message in messages) {
        await _put(message);
      }
    }),
  );

  @override
  Future<Result<void>> recover() => guardDatabase(
    () => _db.transaction(() async {
      final rows = await (_db.select(
        _db.messages,
      )..where((t) => t.pending.equals(true))).map(_fromRow).get();
      for (final message in rows) {
        await _put(
          message.copyWith(
            status: message.status == MessageStatus.streaming
                ? MessageStatus.interrupted
                : null,
            toolCalls: [
              for (final call in message.toolCalls)
                call.copyWith(state: call.state.recovered),
            ],
          ),
        );
      }
    }),
  );

  Future<void> _put(Message message) => _db
      .into(_db.messages)
      .insertOnConflictUpdate(
        MessageRow(
          id: message.id,
          conversationId: message.conversationId,
          role: message.role,
          status: message.status,
          content: encodeMessageContent(message),
          searchText: foldText(message.text),
          pending: message.isPending,
          createdAt: message.createdAt,
        ).toCompanion(false),
      );

  @override
  Future<Result<void>> delete(String id) => guardDatabase(
    () => (_db.delete(_db.messages)..where((t) => t.id.equals(id))).go(),
  );

  Selectable<Message> _select(
    String conversationId, {
    bool newestFirst = false,
    int? limit,
  }) {
    final mode = newestFirst ? OrderingMode.desc : OrderingMode.asc;
    final query = _db.select(_db.messages)
      ..where((t) => t.conversationId.equals(conversationId))
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: mode),
        // À date égale, l'ordre d'enregistrement.
        (t) => OrderingTerm(expression: t.rowId, mode: mode),
      ]);
    if (limit != null) query.limit(limit);
    return query.map(_fromRow);
  }

  static Message _fromRow(MessageRow row) => decodeMessageContent(
    row.content,
    Message(
      id: row.id,
      conversationId: row.conversationId,
      role: row.role,
      status: row.status,
      createdAt: row.createdAt,
    ),
  );
}
