import '../../../core/errors/result.dart';
import 'mcp_client.dart';
import 'mcp_server.dart';
import 'server_catalog.dart';

enum SessionPhase {
  disabled,
  connecting,
  connected,
  authRequired,
  offline,
  error,
}

/// État d'un serveur à un instant donné, pour l'affichage.
class ServerSession {
  const ServerSession({
    required this.server,
    required this.phase,
    this.info,
    this.catalog,
    this.failure,
    this.refreshing = false,
    this.willRetry = false,
  });

  final McpServer server;
  final SessionPhase phase;
  final McpServerInfo? info;

  /// Dernier contenu connu, `null` si le serveur n'a jamais répondu.
  final ServerCatalog? catalog;
  final AppFailure? failure;
  final bool refreshing;

  /// Une nouvelle tentative est prévue.
  final bool willRetry;

  bool get isConnected => phase == SessionPhase.connected;

  /// [failure] n'est gardé que s'il est redonné.
  ServerSession copyWith({
    McpServer? server,
    SessionPhase? phase,
    McpServerInfo? info,
    ServerCatalog? catalog,
    AppFailure? failure,
    bool refreshing = false,
    bool willRetry = false,
  }) => ServerSession(
    server: server ?? this.server,
    phase: phase ?? this.phase,
    info: info ?? this.info,
    catalog: catalog ?? this.catalog,
    failure: failure,
    refreshing: refreshing,
    willRetry: willRetry,
  );
}
