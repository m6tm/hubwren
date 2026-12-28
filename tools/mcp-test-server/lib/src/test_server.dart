import 'dart:io';

import 'package:mcp_dart/mcp_dart.dart';

import 'oauth_server.dart';
import 'tools.dart';

export 'tools.dart' show NoteStore, trappedText;

/// Le serveur MCP de test : Streamable HTTP sur [httpUrl] et, si demandé,
/// l'ancien HTTP+SSE sur [sseUrl].
class TestMcpServer {
  TestMcpServer._(
    this._http,
    this._sse,
    this._sseSessions,
    this.notes,
    this.oauth,
    this._host,
  );

  final StreamableMcpServer _http;
  final HttpServer? _sse;
  final List<SseServerManager> _sseSessions;
  final Object _host;
  final NoteStore notes;
  final TestOAuthServer? oauth;

  Uri get httpUrl => Uri.parse('http://$_host:${_http.boundPort}/mcp');
  Uri? get sseUrl =>
      _sse == null ? null : Uri.parse('http://$_host:${_sse.port}/sse');

  /// [token] exige `Authorization: Bearer <token>`. [withOAuth] exige un jeton
  /// délivré par un [TestOAuthServer] lancé en même temps. [publicUrl] et
  /// [issuerUrl] sont les adresses vues de l'extérieur derrière un tunnel.
  static Future<TestMcpServer> start({
    String host = '127.0.0.1',
    int port = 0,
    int ssePort = 0,
    int oauthPort = 0,
    bool withSse = true,
    bool withOAuth = false,
    bool trapped = false,
    String? token,
    Set<String> allowedHosts = const {},
    Uri? publicUrl,
    Uri? issuerUrl,
    McpProtocol protocol = McpProtocol.stable,
    Duration slowToolDelay = const Duration(seconds: 5),
  }) async {
    final hosts = {'localhost', '127.0.0.1', ...allowedHosts};
    final notes = NoteStore();
    McpServer build(McpProtocol protocol) => buildMcpServer(
      store: notes,
      trapped: trapped,
      slowToolDelay: slowToolDelay,
      protocol: protocol,
    );

    TestOAuthServer? oauth;
    if (withOAuth) {
      if (port == 0 && publicUrl == null) port = await _freePort();
      oauth = await TestOAuthServer.start(
        resource: publicUrl ?? Uri.parse('http://127.0.0.1:$port/mcp'),
        host: host,
        port: oauthPort,
        issuer: issuerUrl,
      );
    }

    bool allowed(HttpRequest request) {
      final authorization = request.headers.value('authorization');
      if (oauth != null) return oauth.accepts(authorization);
      return token == null || authorization == 'Bearer $token';
    }

    final needsAuth = oauth != null || token != null;
    final http = StreamableMcpServer(
      serverFactory: (_) => build(protocol),
      host: host,
      port: port,
      protocol: protocol,
      allowedHosts: hosts,
      authenticationHandler: needsAuth
          ? (request) => allowed(request)
                ? const StreamableMcpAuthenticationResult.allow()
                : const StreamableMcpAuthenticationResult.unauthorized()
          : null,
      // Sans ces métadonnées, le SDK répondrait 403 au lieu de 401.
      oauthProtectedResource: !needsAuth
          ? null
          : OAuthProtectedResourceOptions(
              metadata: OAuthProtectedResourceMetadata(
                resource:
                    oauth?.resource ??
                    publicUrl ??
                    Uri.parse('http://127.0.0.1:$port/mcp'),
                authorizationServers: [?oauth?.issuer],
              ),
              metadataUri: publicUrl?.resolve(
                '/.well-known/oauth-protected-resource${publicUrl.path}',
              ),
            ),
    );
    await http.start();

    HttpServer? sse;
    final sessions = <SseServerManager>[];
    if (withSse) {
      sse = await HttpServer.bind(host, ssePort);
      _serveSse(sse, sessions, () => build(McpProtocol.legacy), allowed, hosts);
    }
    return TestMcpServer._(
      http,
      sse,
      sessions,
      notes,
      oauth,
      host == '0.0.0.0' ? '127.0.0.1' : host,
    );
  }

  /// Un serveur MCP par connexion : un même `McpServer` ne peut servir qu'un
  /// seul client à la fois.
  static void _serveSse(
    HttpServer server,
    List<SseServerManager> managers,
    McpServer Function() build,
    bool Function(HttpRequest) allowed,
    Set<String> hosts,
  ) {
    server.listen((request) async {
      if (!allowed(request)) {
        request.response
          ..statusCode = HttpStatus.unauthorized
          ..headers.set('www-authenticate', 'Bearer');
        await request.response.close();
        return;
      }
      if (request.uri.path == '/sse' && request.method == 'GET') {
        managers.removeWhere((manager) => manager.activeSseTransports.isEmpty);
        final manager = SseServerManager(
          build(),
          enableDnsRebindingProtection: true,
          allowedHosts: hosts,
        );
        final handled = manager.handleRequest(request);
        managers.add(manager);
        await handled;
        return;
      }
      final sessionId = request.uri.queryParameters['sessionId'];
      for (final manager in managers) {
        if (manager.activeSseTransports.containsKey(sessionId)) {
          await manager.handleRequest(request);
          return;
        }
      }
      // Un ancien serveur répond ainsi à un client Streamable HTTP.
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    });
  }

  static Future<int> _freePort() async {
    final socket = await ServerSocket.bind('127.0.0.1', 0);
    final port = socket.port;
    await socket.close();
    return port;
  }

  Future<void> close() async {
    await _http.stop();
    // Ces flux sont détachés du serveur HTTP : les fermer un par un.
    for (final manager in _sseSessions) {
      for (final transport in [...manager.activeSseTransports.values]) {
        await transport.close();
      }
    }
    await _sse?.close(force: true);
    await oauth?.close();
  }
}
