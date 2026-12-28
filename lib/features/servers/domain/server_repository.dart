import '../../../core/errors/result.dart';
import 'mcp_client.dart';
import 'mcp_server.dart';
import 'server_catalog.dart';

/// Les erreurs des flux sont des [AppFailure].
abstract interface class ServerRepository {
  /// Tous les serveurs, par nom, à chaque changement.
  Stream<List<McpServer>> watchAll();

  Future<Result<McpServer?>> find(String id);

  /// Crée ou remplace.
  Future<Result<void>> save(McpServer server);

  Future<Result<void>> setEnabled(String id, {required bool enabled});

  /// Ne touche qu'à l'état de la connexion, pour ne pas écraser une
  /// modification faite au même moment.
  Future<Result<void>> saveConnection(
    String id, {
    required ServerStatus status,
    required DateTime at,
    McpTransport? detectedTransport,
  });

  /// Dernier contenu connu du serveur, montré quand il est hors ligne.
  Future<Result<ServerCatalog?>> readCatalog(String id);

  Future<Result<void>> saveCatalog(String id, ServerCatalog catalog);

  /// Supprime aussi ses règles d'outils et ses secrets.
  Future<Result<void>> delete(String id);
}
