import 'package:drift/drift.dart';

import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/message.dart';
import 'message_content.dart';

class DriftMessageRepository implements MessageRepository {
  const DriftMessageRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Message>> watchConversation(String conversationId) =>
      _select(conversationId).watch().guarded();

  @override
  Future<Result<List<Message>>> readConversation(String conversationId) =>
      guardDatabase(() => _select(conversationId).get());

  @override
  Future<Result<void>> save(Message message) => guardDatabase(
    () => _db
        .into(_db.messages)
        .insertOnConflictUpdate(
          MessageRow(
            id: message.id,
            conversationId: message.conversationId,
            role: message.role,
            status: message.status,
            content: encodeMessageContent(message),
            createdAt: message.createdAt,
          ).toCompanion(false),
        ),
  );

  @override
  Future<Result<void>> delete(String id) => guardDatabase(
    () => (_db.delete(_db.messages)..where((t) => t.id.equals(id))).go(),
  );

  Selectable<Message> _select(String conversationId) =>
      (_db.select(_db.messages)
            ..where((t) => t.conversationId.equals(conversationId))
            ..orderBy([
              (t) => OrderingTerm(expression: t.createdAt),
              // À date égale, l'ordre d'enregistrement.
              (t) => OrderingTerm(expression: t.rowId),
            ]))
          .map(
            (row) => decodeMessageContent(
              row.content,
              Message(
                id: row.id,
                conversationId: row.conversationId,
                role: row.role,
                status: row.status,
                createdAt: row.createdAt,
              ),
            ),
          );
}
