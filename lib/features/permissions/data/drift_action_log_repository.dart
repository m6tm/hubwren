import 'package:drift/drift.dart';

import '../../../core/errors/result.dart';
import '../../../core/logging/redactor.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../../ai_providers/domain/context_window.dart';
import '../../chat/domain/message.dart';
import '../domain/action_log.dart';

class DriftActionLogRepository implements ActionLogRepository {
  const DriftActionLogRepository(this._db);

  final AppDatabase _db;

  /// Longueur au-delà de laquelle un texte est tronqué.
  static const maxLength = 20000;

  @override
  Stream<List<ActionLogEntry>> watch({
    ActionLogFilter filter = const ActionLogFilter(),
    int limit = 100,
  }) {
    final query = _db.select(_db.actionLog)
      ..orderBy([
        (t) => OrderingTerm.desc(t.startedAt),
        (t) => OrderingTerm.desc(t.rowId),
      ])
      ..limit(limit);
    if (filter.serverId case final id?) {
      query.where((t) => t.serverId.equals(id));
    }
    if (filter.states.isNotEmpty) {
      query.where((t) => t.state.isInValues(filter.states));
    }
    if (filter.since case final since?) {
      query.where(
        (t) => t.startedAt.isBiggerOrEqualValue(
          const TimeConverter().toSql(since),
        ),
      );
    }
    if (filter.tool.isNotEmpty) {
      query.where(
        (t) => FunctionCallExpression<int>('instr', [
          t.toolName.lower(),
          Variable(filter.tool).lower(),
        ]).isBiggerThanValue(0),
      );
    }
    return query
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
            problem: row.problem,
            approval: row.approval,
            conversationId: row.conversationId,
            startedAt: row.startedAt,
            duration: row.durationMs == null
                ? null
                : Duration(milliseconds: row.durationMs!),
          ),
        )
        .watch()
        .guarded();
  }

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
            arguments:
                _short(Redactor.json(entry.arguments))! as Map<String, Object?>,
            origin: entry.origin,
            state: entry.state,
            result: switch (entry.result) {
              final text? => truncateResult(Redactor.text(text), maxLength),
              null => null,
            },
            problem: entry.problem,
            approval: entry.approval,
            conversationId: entry.conversationId,
            startedAt: entry.startedAt,
            durationMs: entry.duration?.inMilliseconds,
          ).toCompanion(false),
        ),
  );

  static Object? _short(Object? value) => switch (value) {
    final String text => truncateResult(text, maxLength),
    final List<Object?> list => [for (final item in list) _short(item)],
    final Map<String, Object?> map => map.map(
      (key, value) => MapEntry(key, _short(value)),
    ),
    _ => value,
  };

  @override
  Future<Result<void>> recover() => guardDatabase(
    () =>
        (_db.update(
          _db.actionLog,
        )..where((t) => t.state.equalsValue(ToolCallState.running))).write(
          const ActionLogCompanion(
            state: Value(ToolCallState.unknown),
            problem: Value(ToolProblem.noAnswer),
          ),
        ),
  );

  @override
  Future<Result<void>> deleteBefore(DateTime date) => guardDatabase(
    () =>
        (_db.delete(_db.actionLog)..where(
              (t) => t.startedAt.isSmallerThanValue(
                const TimeConverter().toSql(date),
              ),
            ))
            .go(),
  );

  @override
  Future<Result<void>> clear() =>
      guardDatabase(() => _db.delete(_db.actionLog).go());
}
