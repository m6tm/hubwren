// Les anciens serveurs HTTP+SSE restent à prendre en charge (SRV-1).
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:mcp_dart/mcp_dart.dart' as sdk;

import '../../../core/errors/result.dart';
import '../../../core/network/url_policy.dart';
import '../domain/mcp_client.dart';
import 'oauth_session.dart';

/// [McpClient] fondé sur le SDK `mcp_dart`. Seul fichier, avec
/// `oauth_session.dart`, qui connaît ses types.
class McpDartClient implements McpClient {
  McpDartClient({
    required this._httpClient,
    this._authorizer,
    this.connectTimeout = const Duration(seconds: 30),
  });

  /// Appelé à chaque connexion ; le client créé est fermé avec elle.
  final http.Client Function() _httpClient;
  final McpAuthorizer? _authorizer;
  final Duration connectTimeout;

  sdk.McpClient? _client;
  OAuthSession? _oauth;

  @override
  Future<Result<McpServerInfo>> connect(McpEndpoint endpoint) async {
    if (!UrlPolicy.allows(endpoint.url)) return const Err(McpUrlRefused());
    await close();

    final authorizer = _authorizer;
    if (authorizer == null ||
        endpoint.transport == McpTransport.sse ||
        _hasAuthorization(endpoint)) {
      return _open(endpoint, null);
    }

    // Les jetons d'une session ne servent qu'au serveur qui les a demandés.
    var oauth = _oauth;
    if (oauth == null || oauth.serverUrl != endpoint.url) {
      oauth = _oauth = OAuthSession(endpoint.url, authorizer);
    }
    final first = await _open(endpoint, oauth);
    if (first case Err(failure: McpAuthRequired())) {
      try {
        await oauth.authorize(
          httpClient: _httpClient,
          trustedHosts: endpoint.trustedOAuthHosts,
        );
      } catch (error) {
        return Err(_mapError(error));
      }
      return _open(endpoint, oauth);
    }
    return first;
  }

  static bool _hasAuthorization(McpEndpoint endpoint) => endpoint.headers.keys
      .any((name) => name.toLowerCase() == 'authorization');

  sdk.Transport _buildTransport(McpEndpoint endpoint, OAuthSession? oauth) {
    switch (endpoint.transport) {
      case McpTransport.streamableHttp:
        // Le SDK crée lui-même son client HTTP, sans option pour fournir le
        // nôtre ; `runWithClient` le remplace pendant la construction.
        return http.runWithClient(
          () => sdk.StreamableHttpClientTransport(
            endpoint.url,
            opts: sdk.StreamableHttpClientTransportOptions(
              // Sans jeton, le SDK exigerait une connexion même d'un serveur
              // ouvert à tous.
              authProvider: (oauth?.hasTokens ?? false) ? oauth : null,
              requestInit: {
                'headers': <String, dynamic>{...endpoint.headers},
              },
            ),
          ),
          _httpClient,
        );
      case McpTransport.sse:
        return http.runWithClient(
          () => sdk.SseClientTransport(
            endpoint.url,
            opts: sdk.SseClientTransportOptions(headers: endpoint.headers),
          ),
          _httpClient,
        );
    }
  }

  Future<Result<McpServerInfo>> _open(
    McpEndpoint endpoint,
    OAuthSession? oauth,
  ) async {
    if (endpoint.transport == McpTransport.sse) {
      return _tryOpen(endpoint, oauth, sdk.McpProtocol.legacy);
    }
    final result = await _tryOpen(endpoint, oauth, sdk.McpProtocol.stable);
    if (result case Err(:final failure) when _speaksOldProtocol(failure)) {
      final retry = await _tryOpen(endpoint, oauth, sdk.McpProtocol.legacy);
      // En cas de double échec, la première erreur est la plus parlante.
      return retry is Ok ? retry : result;
    }
    return result;
  }

  /// Le profil `stable` du SDK se replie seul vers l'ancien protocole, sauf
  /// quand le serveur annonce ses versions (-32022) ou refuse par un autre code
  /// HTTP que 400.
  static bool _speaksOldProtocol(AppFailure failure) => switch (failure) {
    McpServerError(:final code) =>
      code == sdk.ErrorCode.unsupportedProtocolVersion.value,
    McpHttpError(:final status) => const {405, 406, 415, 422}.contains(status),
    _ => false,
  };

  Future<Result<McpServerInfo>> _tryOpen(
    McpEndpoint endpoint,
    OAuthSession? oauth,
    sdk.McpProtocol protocol,
  ) async {
    final transport = _buildTransport(endpoint, oauth);
    final client = sdk.McpClient(
      const sdk.Implementation(name: 'hubwren', version: '0.1.0'),
      options: sdk.McpClientOptions(protocol: protocol),
    );
    try {
      await client.connect(transport).timeout(connectTimeout);
      final server = client.getServerVersion();
      _client = client;
      return Ok(
        McpServerInfo(
          name: server?.name ?? '',
          version: server?.version ?? '',
          protocolVersion: client.getProtocolVersion() ?? '',
          capabilities: client.getServerCapabilities()?.toJson() ?? const {},
          instructions: client.getInstructions(),
        ),
      );
    } catch (error) {
      await _closeQuietly(transport);
      return Err(_mapError(error));
    }
  }

  @override
  Future<Result<List<McpTool>>> listTools() => _run((client) async {
    try {
      final tools = await _allPages((cursor) async {
        final page = await client.listTools(
          params: sdk.ListToolsRequest(cursor: cursor),
        );
        return (page.tools, page.nextCursor);
      });
      return [for (final tool in tools) _toolFromJson(tool.toJson())];
    } on sdk.McpError catch (error) {
      if (!error.message.startsWith('Failed to parse result')) rethrow;
      // Le SDK rejette toute la liste si un seul schéma le surprend, comme un
      // `default` mal typé. On relit alors les outils sans les interpréter.
      return _allPages((cursor) async {
        final page = await client.request(
          sdk.JsonRpcListToolsRequest(
            id: -1, // Remplacé par le SDK.
            params: sdk.ListToolsRequest(cursor: cursor).toJson(),
          ),
          _RawResult.new,
        );
        return (
          [
            for (final tool in page.json['tools'] as List<Object?>)
              if (tool case {'name': String _}) _toolFromJson(tool.cast()),
          ],
          page.json['nextCursor'] as String?,
        );
      });
    }
  });

  static McpTool _toolFromJson(Map<String, Object?> json) {
    T? read<T>(Map<String, Object?>? from, String key) => switch (from?[key]) {
      final T value => value,
      _ => null,
    };
    final annotations = read<Map<Object?, Object?>>(
      json,
      'annotations',
    )?.cast<String, Object?>();
    return McpTool(
      name: json['name']! as String,
      title: read(json, 'title') ?? read(annotations, 'title'),
      description: read(json, 'description'),
      inputSchema:
          read<Map<Object?, Object?>>(json, 'inputSchema')?.cast() ?? const {},
      readOnlyHint: read(annotations, 'readOnlyHint'),
      destructiveHint: read(annotations, 'destructiveHint'),
    );
  }

  @override
  Future<Result<List<McpResource>>> listResources() => _run((client) async {
    final resources = await _allPages((cursor) async {
      final page = await client.listResources(
        params: sdk.ListResourcesRequest(cursor: cursor),
      );
      return (page.resources, page.nextCursor);
    });
    return [
      for (final resource in resources)
        McpResource(
          uri: resource.uri,
          name: resource.name,
          description: resource.description,
        ),
    ];
  });

  @override
  Future<Result<List<McpPrompt>>> listPrompts() => _run((client) async {
    final prompts = await _allPages((cursor) async {
      final page = await client.listPrompts(
        params: sdk.ListPromptsRequest(cursor: cursor),
      );
      return (page.prompts, page.nextCursor);
    });
    return [
      for (final prompt in prompts)
        McpPrompt(name: prompt.name, description: prompt.description),
    ];
  });

  @override
  Future<Result<Map<String, Object?>>> readResource(String uri) => _run(
    (client) async =>
        (await client.readResource(sdk.ReadResourceRequest(uri: uri))).toJson(),
  );

  @override
  Future<Result<Map<String, Object?>>> getPrompt(
    String name, {
    Map<String, String> arguments = const {},
  }) => _run(
    (client) async => (await client.getPrompt(
      sdk.GetPromptRequest(name: name, arguments: arguments),
    )).toJson(),
  );

  @override
  Future<Result<McpToolResult>> callTool(
    String name,
    Map<String, Object?> arguments, {
    Duration timeout = const Duration(seconds: 60),
    Future<void>? cancel,
  }) async {
    final abort = sdk.BasicAbortController();
    var cancelled = false;
    unawaited(
      cancel?.then((_) {
        cancelled = true;
        abort.abort();
      }),
    );
    final result = await _run((client) async {
      final result = await client.callTool(
        sdk.CallToolRequest(name: name, arguments: arguments),
        options: sdk.RequestOptions(timeout: timeout, signal: abort.signal),
      );
      return McpToolResult(
        text: result.content
            .whereType<sdk.TextContent>()
            .map((content) => content.text)
            .join('\n'),
        isError: result.isError,
        raw: result.toJson(),
      );
    });
    return cancelled && result is Err ? const Err(McpCancelled()) : result;
  }

  @override
  Future<void> close() async {
    final client = _client;
    _client = null;
    try {
      await client?.close();
    } catch (_) {
      // La connexion est abandonnée quoi qu'il arrive.
    }
  }

  static Future<void> _closeQuietly(sdk.Transport transport) async {
    try {
      await transport.close();
    } catch (_) {
      // Rien à récupérer d'un transport abandonné.
    }
  }

  Future<Result<T>> _run<T>(Future<T> Function(sdk.McpClient) action) async {
    final client = _client;
    if (client == null) return const Err(McpNotConnected());
    try {
      return Ok(await action(client));
    } catch (error) {
      return Err(_mapError(error));
    }
  }

  /// Un serveur défectueux pourrait renvoyer des pages sans fin.
  static const _maxPages = 100;

  static Future<List<T>> _allPages<T>(
    Future<(List<T>, String?)> Function(String? cursor) fetch,
  ) async {
    final items = <T>[];
    String? cursor;
    for (var page = 0; page < _maxPages; page++) {
      final (batch, next) = await fetch(cursor);
      items.addAll(batch);
      if (next == null) break;
      cursor = next;
    }
    return items;
  }

  /// Le SDK ne donne le code HTTP d'un envoi refusé que dans le message.
  static final _httpStatus = RegExp(
    r'^Error POSTing to endpoint \(HTTP (\d{3})\)',
  );

  static McpFailure _mapError(Object error) {
    if (error is sdk.McpError && error.code == 0) {
      if (_httpStatus.firstMatch(error.message)?[1] case final status?) {
        return status == '401'
            ? const McpAuthRequired()
            : McpHttpError(int.parse(status), error.message);
      }
    }
    return switch (error) {
      UntrustedOAuthHost(:final host) => McpOAuthHostUntrusted(host),
      sdk.UnauthorizedError(:final message) => McpAuthRequired(message),
      sdk.StreamableHttpError(code: 401) => const McpAuthRequired(),
      sdk.SseClientError(code: 401) => const McpAuthRequired(),
      sdk.StreamableHttpError(:final int code, :final message) ||
      sdk.SseClientError(
        :final int code,
        :final message,
      ) => McpHttpError(code, message),
      sdk.McpError(:final code)
          when code == sdk.ErrorCode.requestTimeout.value =>
        const McpTimeout(),
      sdk.McpError(:final code, :final message)
          when code == sdk.ErrorCode.connectionClosed.value =>
        McpUnreachable(message),
      sdk.McpError(:final code, :final message) => McpServerError(
        code,
        message,
      ),
      TimeoutException() => const McpTimeout(),
      http.ClientException(:final message) => McpUnreachable(message),
      SocketException(:final message) => McpUnreachable(message),
      HandshakeException(:final message) => McpUnreachable(message),
      sdk.SseClientError(:final message) => McpUnreachable(message),
      _ => McpProtocolError('${error.runtimeType}'),
    };
  }
}

/// Résultat laissé tel quel, pour les réponses que le SDK ne sait pas lire.
class _RawResult implements sdk.BaseResultData {
  _RawResult(this.json);

  final Map<String, dynamic> json;

  @override
  Map<String, dynamic>? get meta => null;

  @override
  Map<String, dynamic> toJson() => json;
}
