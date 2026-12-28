import 'package:drift/drift.dart';

import '../../../core/domain/secret_store.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/mcp_server.dart';
import '../domain/server_repository.dart';

class DriftServerRepository implements ServerRepository {
  const DriftServerRepository(this._db, this._secrets);

  final AppDatabase _db;
  final SecretStore _secrets;

  @override
  Stream<List<McpServer>> watchAll() =>
      (_db.select(_db.servers)..orderBy([
            (t) => OrderingTerm(expression: t.name.collate(Collate.noCase)),
            (t) => OrderingTerm(expression: t.id),
          ]))
          .map(_fromRow)
          .watch()
          .guarded();

  @override
  Future<Result<McpServer?>> find(String id) => guardDatabase(
    () => (_db.select(
      _db.servers,
    )..where((t) => t.id.equals(id))).map(_fromRow).getSingleOrNull(),
  );

  @override
  Future<Result<void>> save(McpServer server) => guardDatabase(
    () => _db
        .into(_db.servers)
        .insertOnConflictUpdate(
          ServerRow(
            id: server.id,
            name: server.name,
            url: '${server.url}',
            transport: server.transport,
            isGateway: server.isGateway,
            headers: server.headers,
            secretHeaderNames: server.secretHeaders.toList(),
            enabled: server.enabled,
            status: server.status,
            statusAt: server.statusAt,
          ).toCompanion(false),
        ),
  );

  @override
  Future<Result<void>> delete(String id) async {
    // Les secrets d'abord : en cas d'échec, le serveur reste visible et la
    // suppression peut être refaite.
    if (await _secrets.deleteServer(id) case Err(:final failure)) {
      return Err(failure);
    }
    return guardDatabase(
      () => (_db.delete(_db.servers)..where((t) => t.id.equals(id))).go(),
    );
  }

  static McpServer _fromRow(ServerRow row) => McpServer(
    id: row.id,
    name: row.name,
    url: Uri.parse(row.url),
    transport: row.transport,
    isGateway: row.isGateway,
    headers: row.headers.cast(),
    secretHeaders: row.secretHeaderNames.toSet(),
    enabled: row.enabled,
    status: row.status,
    statusAt: row.statusAt,
  );
}
