// Les anciens serveurs HTTP+SSE restent à prendre en charge (SRV-1).
// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:mcp_dart/mcp_dart.dart' as sdk;

import '../../../core/app_info.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/network_exception.dart';
import '../../../core/domain/url_policy.dart';
import '../domain/mcp_client.dart';

/// [McpClient] fondé sur le SDK `mcp_dart`, dont aucun type ne sort de `data/`.
class McpDartClient implements McpClient {
  McpDartClient({
    required this._httpClient,
    this.connectTimeout = const Duration(seconds: 30),
  });

  /// Appelé à chaque connexion ; le client créé est fermé avec elle.
  final http.Client Function(Uri serverUrl) _httpClient;

  /// Pour chaque transport essayé.
  final Duration connectTimeout;

  final _events = StreamController<McpEvent>.broadcast();
  sdk.McpClient? _client;

  /// Connexion en cours d'ouverture.
  sdk.Transport? _opening;

  /// Change à chaque demande : le résultat d'une demande dépassée est jeté.
  int _generation = 0;

  @override
  Stream<McpEvent> get events => _events.stream;

  @override
  Future<Result<McpServerInfo>> connect(McpEndpoint endpoint) async {
    if (!UrlPolicy.allows(endpoint.url)) return const Err(UrlRefused());
    await close();
    final generation = _generation;
    final result = switch (endpoint.transport) {
      McpTransport.streamableHttp => await _openHttp(endpoint, generation),
      McpTransport.sse => await _openSse(endpoint, generation),
      null => await _detect(endpoint, generation),
    };
    return generation == _generation ? result : const Err(Cancelled());
  }

  /// Streamable HTTP, puis HTTP+SSE si la réponse ressemble à celle d'un ancien
  /// serveur. Un serveur injoignable ou protégé n'est interrogé qu'une fois.
  Future<Result<McpServerInfo>> _detect(
    McpEndpoint endpoint,
    int generation,
  ) async {
    final http = await _openHttp(endpoint, generation);
    final mayBeOld = switch (http) {
      Err(failure: HttpFailure(:final status)) => status >= 400 && status < 500,
      Err(failure: McpProtocolError() || McpServerError()) => true,
      _ => false,
    };
    if (!mayBeOld || generation != _generation) return http;
    final sse = await _openSse(endpoint, generation);
    if (sse is Ok || sse is Err<McpServerInfo> && sse.failure is AuthRequired) {
      return sse;
    }
    final (first, second) = ((http as Err).failure, (sse as Err).failure);
    return Err(McpTransportUnknown('HTTP : $first ; SSE : $second'));
  }

  sdk.Transport _buildTransport(McpEndpoint endpoint, McpTransport kind) {
    switch (kind) {
      case McpTransport.streamableHttp:
        // Le SDK crée lui-même son client HTTP, sans option pour fournir le
        // nôtre ; `runWithClient` le remplace pendant la construction.
        return http.runWithClient(
          () => sdk.StreamableHttpClientTransport(
            endpoint.url,
            opts: sdk.StreamableHttpClientTransportOptions(
              requestInit: {
                'headers': <String, dynamic>{...endpoint.headers},
              },
            ),
          ),
          () => _httpClient(endpoint.url),
        );
      case McpTransport.sse:
        return http.runWithClient(
          () => sdk.SseClientTransport(
            endpoint.url,
            opts: sdk.SseClientTransportOptions(headers: endpoint.headers),
          ),
          () => _httpClient(endpoint.url),
        );
    }
  }

  Future<Result<McpServerInfo>> _openSse(
    McpEndpoint endpoint,
    int generation,
  ) => _tryOpen(endpoint, McpTransport.sse, sdk.McpProtocol.legacy, generation);

  Future<Result<McpServerInfo>> _openHttp(
    McpEndpoint endpoint,
    int generation,
  ) async {
    Future<Result<McpServerInfo>> open(sdk.McpProtocol protocol) =>
        _tryOpen(endpoint, McpTransport.streamableHttp, protocol, generation);
    final result = await open(sdk.McpProtocol.stable);
    if (result case Err(:final failure)
        when _speaksOldProtocol(failure) && generation == _generation) {
      final retry = await open(sdk.McpProtocol.legacy);
      // En cas de double échec, la première erreur est la plus parlante.
      return retry is Ok ? retry : result;
    }
    return result;
  }

  /// Le profil `stable` du SDK se replie seul vers l'ancien protocole, sauf
  /// quand le serveur annonce ses versions (-32022) ou refuse par un autre code
  /// HTTP que 400. La passerelle supergateway répond ainsi 404.
  static bool _speaksOldProtocol(AppFailure failure) => switch (failure) {
    McpServerError(:final code) =>
      code == sdk.ErrorCode.unsupportedProtocolVersion.value,
    HttpFailure(:final status) => const {
      404,
      405,
      406,
      415,
      422,
    }.contains(status),
    _ => false,
  };

  Future<Result<McpServerInfo>> _tryOpen(
    McpEndpoint endpoint,
    McpTransport kind,
    sdk.McpProtocol protocol,
    int generation,
  ) async {
    final transport = _opening = _buildTransport(endpoint, kind);
    final client = sdk.McpClient(
      const sdk.Implementation(name: 'hubwren', version: appVersion),
      options: sdk.McpClientOptions(protocol: protocol),
    );
    try {
      await client.connect(transport).timeout(connectTimeout);
      if (generation != _generation) {
        await _closeQuietly(transport);
        return const Err(Cancelled());
      }
      final server = client.getServerVersion();
      _client = client;
      _listen(client);
      return Ok(
        McpServerInfo(
          name: server?.name ?? '',
          version: server?.version ?? '',
          protocolVersion: client.getProtocolVersion() ?? '',
          capabilities: client.getServerCapabilities()?.toJson() ?? const {},
          instructions: client.getInstructions(),
          transport: kind,
        ),
      );
    } catch (error) {
      await _closeQuietly(transport);
      return Err(_mapError(error));
    } finally {
      if (identical(_opening, transport)) _opening = null;
    }
  }

  void _listen(sdk.McpClient client) {
    void emit(McpEvent event) {
      if (identical(_client, client)) _events.add(event);
    }

    client
      ..onclose = (() => emit(McpEvent.closed))
      ..setNotificationHandler<sdk.JsonRpcToolListChangedNotification>(
        sdk.Method.notificationsToolsListChanged,
        (_) async => emit(McpEvent.toolsChanged),
        (_, _) => const sdk.JsonRpcToolListChangedNotification(),
      )
      ..setNotificationHandler<sdk.JsonRpcResourceListChangedNotification>(
        sdk.Method.notificationsResourcesListChanged,
        (_) async => emit(McpEvent.resourcesChanged),
        (_, _) => const sdk.JsonRpcResourceListChangedNotification(),
      )
      ..setNotificationHandler<sdk.JsonRpcPromptListChangedNotification>(
        sdk.Method.notificationsPromptsListChanged,
        (_) async => emit(McpEvent.promptsChanged),
        (_, _) => const sdk.JsonRpcPromptListChangedNotification(),
      );
    unawaited(_subscribe(client));
  }

  /// Depuis le protocole `2026-07-28`, un serveur n'annonce ses changements
  /// que sur un abonnement. Sans lui, les listes restent utilisables.
  Future<void> _subscribe(sdk.McpClient client) async {
    final capabilities = client.getServerCapabilities();
    bool? wanted(bool? announced) => (announced ?? false) ? true : null;
    final filter = sdk.SubscriptionFilter(
      toolsListChanged: wanted(capabilities?.tools?.listChanged),
      promptsListChanged: wanted(capabilities?.prompts?.listChanged),
      resourcesListChanged: wanted(capabilities?.resources?.listChanged),
    );
    if (filter.toJson().isEmpty) return;
    while (identical(_client, client)) {
      try {
        final subscription = client.listenSubscriptions(
          sdk.SubscriptionsListenRequest(notifications: filter),
        );
        // Les annonces passent aussi par les gestionnaires de [_listen]. Le SDK
        // coupe l'abonnement si personne ne lit ce flux.
        subscription.notifications.listen(null, onError: (_) {});
        subscription.done.ignore();
        // Échoue si le serveur ne propose pas d'abonnement.
        await subscription.acknowledged;
        await subscription.done.then<void>((_) {}, onError: (_) {});
      } catch (_) {
        return;
      }
      // Un relais a pu fermer un flux resté muet.
      await Future<void>.delayed(const Duration(seconds: 5));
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
          name: resource.title ?? resource.name,
          description: resource.description,
          mimeType: resource.mimeType,
          size: resource.size,
        ),
    ];
  });

  @override
  Future<Result<List<McpResourceTemplate>>> listResourceTemplates() =>
      _run((client) async {
        final templates = await _allPages((cursor) async {
          final page = await client.listResourceTemplates(
            params: sdk.ListResourceTemplatesRequest(cursor: cursor),
          );
          return (page.resourceTemplates, page.nextCursor);
        });
        return [
          for (final template in templates)
            McpResourceTemplate(
              uriTemplate: template.uriTemplate,
              name: template.title ?? template.name,
              description: template.description,
              mimeType: template.mimeType,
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
        McpPrompt(
          name: prompt.name,
          title: prompt.title,
          description: prompt.description,
          arguments: [
            for (final argument
                in prompt.arguments ?? const <sdk.PromptArgument>[])
              McpPromptArgument(
                name: argument.name,
                description: argument.description,
                isRequired: argument.required ?? false,
              ),
          ],
        ),
    ];
  });

  @override
  Future<Result<List<McpResourceContent>>> readResource(String uri) => _run((
    client,
  ) async {
    final result = await client.readResource(sdk.ReadResourceRequest(uri: uri));
    return [
      for (final content in result.contents)
        McpResourceContent(
          uri: content.uri,
          mimeType: content.mimeType,
          text: content is sdk.TextResourceContents ? content.text : null,
          // Quatre caractères en base64 valent trois octets.
          binarySize: content is sdk.BlobResourceContents
              ? content.blob.replaceAll('=', '').length * 3 ~/ 4
              : 0,
        ),
    ];
  });

  @override
  Future<Result<List<McpPromptMessage>>> getPrompt(
    String name, {
    Map<String, String> arguments = const {},
  }) => _run((client) async {
    final result = await client.getPrompt(
      sdk.GetPromptRequest(name: name, arguments: arguments),
    );
    return [
      for (final message in result.messages)
        McpPromptMessage(
          fromUser: message.role == sdk.PromptMessageRole.user,
          text: switch (message.content) {
            sdk.TextContent(:final text) => text,
            sdk.EmbeddedResource(
              resource: sdk.TextResourceContents(:final text),
            ) =>
              text,
            _ => null,
          },
        ),
    ];
  });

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
    return cancelled && result is Err ? const Err(Cancelled()) : result;
  }

  @override
  Future<void> close() async {
    _generation++;
    final client = _client;
    _client = null;
    final opening = _opening;
    _opening = null;
    if (opening != null) unawaited(_closeQuietly(opening));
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

  static AppFailure _mapError(Object error) {
    if (networkFailure(error) case final failure?) return failure;
    if (error is sdk.McpError && error.code == 0) {
      if (_httpStatus.firstMatch(error.message)?[1] case final status?) {
        return _httpFailure(int.parse(status), error.message);
      }
    }
    return switch (error) {
      sdk.UnauthorizedError(:final message) => AuthRequired(message),
      sdk.StreamableHttpError(:final int code, :final message) ||
      sdk.SseClientError(
        :final int code,
        :final message,
      ) => _httpFailure(code, message),
      sdk.McpError(:final code)
          when code == sdk.ErrorCode.requestTimeout.value =>
        const RequestTimeout(),
      sdk.McpError(:final code, :final message)
          when code == sdk.ErrorCode.connectionClosed.value =>
        ConnectionLost(message),
      sdk.McpError(:final code, :final message) => McpServerError(
        code,
        message,
      ),
      sdk.SseClientError(:final message) => HostUnreachable(message),
      _ => McpProtocolError('${error.runtimeType}'),
    };
  }

  static AppFailure _httpFailure(int status, String detail) => switch (status) {
    // Le SDK marque ainsi une réponse qui n'est pas du MCP.
    < 100 => McpProtocolError(detail),
    401 => AuthRequired(detail),
    403 => AccessDenied(detail),
    429 => RateLimited(detail: detail),
    502 || 503 || 504 => ServiceUnavailable(detail),
    _ => HttpFailure(status, detail),
  };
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
