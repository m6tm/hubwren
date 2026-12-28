import 'package:drift/drift.dart';

import '../../../core/errors/result.dart';
import '../../../core/logging/redactor.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/action_log.dart';

class DriftActionLogRepository implements ActionLogRepository {
  const DriftActionLogRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<ActionLogEntry>> watchRecent({int limit = 100}) =>
      (_db.select(_db.actionLog)
            ..orderBy([
              (t) => OrderingTerm.desc(t.startedAt),
              (t) => OrderingTerm.desc(t.rowId),
            ])
            ..limit(limit))
          .map(
            (row) => ActionLogEntry(
              id: row.id,
              serverId: row.serverId,
              serverName: row.serverName,
              toolName: row.toolName,
              arguments: row.arguments,
              origin: row.origin,
              state: row.state,
              result: row.result,
              startedAt: row.startedAt,
              duration: row.durationMs == null
                  ? null
                  : Duration(milliseconds: row.durationMs!),
            ),
          )
          .watch()
          .guarded();

  @override
  Future<Result<void>> save(ActionLogEntry entry) => guardDatabase(
    () => _db
        .into(_db.actionLog)
        .insertOnConflictUpdate(
          ActionLogRow(
            id: entry.id,
            serverId: entry.serverId,
            serverName: entry.serverName,
            toolName: entry.toolName,
            arguments: Redactor.json(entry.arguments)! as Map<String, Object?>,
            origin: entry.origin,
            state: entry.state,
            result: entry.result == null ? null : Redactor.text(entry.result!),
            startedAt: entry.startedAt,
            durationMs: entry.duration?.inMilliseconds,
          ).toCompanion(false),
        ),
  );

  @override
  Future<Result<void>> clear() =>
      guardDatabase(() => _db.delete(_db.actionLog).go());
}
