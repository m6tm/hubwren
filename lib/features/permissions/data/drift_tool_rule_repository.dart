import 'package:drift/drift.dart';

import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/tool_rule.dart';

class DriftToolRuleRepository implements ToolRuleRepository {
  const DriftToolRuleRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<ToolRule>> watchAll() =>
      (_db.select(_db.toolRules)..orderBy([
            (t) => OrderingTerm(expression: t.serverId),
            (t) => OrderingTerm(expression: t.toolName),
          ]))
          .map(_fromRow)
          .watch()
          .guarded();

  @override
  Future<Result<ToolRule?>> find(String serverId, String toolName) =>
      guardDatabase(
        () =>
            (_db.select(_db.toolRules)
                  ..where((t) => _matches(t, serverId, toolName)))
                .map(_fromRow)
                .getSingleOrNull(),
      );

  @override
  Future<Result<void>> save(ToolRule rule) => guardDatabase(
    () => _db
        .into(_db.toolRules)
        .insertOnConflictUpdate(
          ToolRuleRow(
            serverId: rule.serverId,
            toolName: rule.toolName,
            decision: rule.decision,
            toolFingerprint: rule.toolFingerprint,
            invalidated: rule.invalidated,
            createdAt: rule.createdAt,
          ).toCompanion(false),
        ),
  );

  @override
  Future<Result<void>> delete(String serverId, String toolName) =>
      guardDatabase(
        () => (_db.delete(
          _db.toolRules,
        )..where((t) => _matches(t, serverId, toolName))).go(),
      );

  static Expression<bool> _matches(
    $ToolRulesTable t,
    String serverId,
    String toolName,
  ) => t.serverId.equals(serverId) & t.toolName.equals(toolName);

  static ToolRule _fromRow(ToolRuleRow row) => ToolRule(
    serverId: row.serverId,
    toolName: row.toolName,
    decision: row.decision,
    toolFingerprint: row.toolFingerprint,
    invalidated: row.invalidated,
    createdAt: row.createdAt,
  );
}
