import '../../../core/errors/result.dart';
import 'mcp_server.dart';

/// Les erreurs des flux sont des [AppFailure].
abstract interface class ServerRepository {
  /// Tous les serveurs, par nom, à chaque changement.
  Stream<List<McpServer>> watchAll();

  Future<Result<McpServer?>> find(String id);

  /// Crée ou remplace.
  Future<Result<void>> save(McpServer server);

  /// Supprime aussi ses règles d'outils et ses secrets.
  Future<Result<void>> delete(String id);
}
