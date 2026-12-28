import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/network/logging_http_client.dart';
import 'package:hubwren/features/servers/data/mcp_dart_client.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:mcp_dart/mcp_dart.dart' show McpProtocol;
import 'package:mcp_test_server/mcp_test_server.dart';

void main() {
  late TestMcpServer server;
  late McpDartClient client;
  final log = <String>[];

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw TestFailure('$failure'),
  };
  AppFailure failure<T>(Result<T> result) => (result as Err<T>).failure;

  void create() {
    log.clear();
    client = McpDartClient(
      httpClient: (_) => LoggingHttpClient(
        log.add,
        inner: http.Client(),
        withHeaderNames: true,
      ),
      connectTimeout: const Duration(seconds: 10),
    );
    addTearDown(client.close);
  }

  Future<void> start({
    String? token,
    bool withOAuth = false,
    bool trapped = false,
    Uri? issuer,
    McpProtocol protocol = McpProtocol.stable,
  }) async {
    server = await TestMcpServer.start(
      token: token,
      withOAuth: withOAuth,
      trapped: trapped,
      issuerUrl: issuer,
      protocol: protocol,
      slowToolDelay: const Duration(seconds: 2),
    );
    addTearDown(server.close);
  }

  test('changement des outils annoncé par abonnement', () async {
    await start();
    create();
    final events = <McpEvent>[];
    client.events.listen(events.add);
    ok(await client.connect(McpEndpoint(url: server.httpUrl)));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    server.notes.announceTools();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(events, [McpEvent.toolsChanged]);
    ok(await client.listTools());
  });

  for (final (label, protocol, transport, version) in [
    (
      'Streamable HTTP',
      McpProtocol.stable,
      McpTransport.streamableHttp,
      '2026-07-28',
    ),
    (
      'Streamable HTTP, ancien protocole',
      McpProtocol.legacy,
      McpTransport.streamableHttp,
      '2025-11-25',
    ),
    ('HTTP+SSE', McpProtocol.stable, McpTransport.sse, '2025-11-25'),
  ]) {
    test('$label : connexion, listes, lecture et appel', () async {
      await start(protocol: protocol);
      create();
      final url = transport == McpTransport.sse
          ? server.sseUrl!
          : server.httpUrl;
      final info = ok(
        await client.connect(McpEndpoint(url: url, transport: transport)),
      );
      expect(info.name, 'hubwren-test-server');
      expect(info.protocolVersion, version);
      expect(info.capabilities, contains('tools'));

      final tools = {for (final t in ok(await client.listTools())) t.name: t};
      expect(
        tools.keys,
        unorderedEquals([
          'echo',
          'get_time',
          'create_note',
          'plan_trip',
          'slow_task',
          'always_fails',
        ]),
      );
      expect(tools['echo']!.readOnlyHint, true);
      expect(tools['create_note']!.destructiveHint, true);
      expect(tools['plan_trip']!.inputSchema['required'], [
        'destination',
        'travellers',
        'transport',
      ]);

      expect(
        ok(await client.listResources()).map((r) => r.uri),
        containsAll(['test://welcome', 'test://notes']),
      );
      final listed = ok(await client.listPrompts()).single;
      expect(listed.name, 'summarize');
      expect(listed.arguments.single.name, 'topic');
      expect(listed.arguments.single.isRequired, true);
      expect(
        ok(await client.readResource('test://welcome')).single.text,
        contains('Bienvenue'),
      );
      final prompt = ok(
        await client.getPrompt('summarize', arguments: {'topic': 'MCP'}),
      ).single;
      expect(prompt.text, 'Résume ce sujet : MCP');
      expect(prompt.fromUser, true);

      final echo = ok(await client.callTool('echo', {'text': 'bonjour'}));
      expect((echo.text, echo.isError), ('bonjour', false));

      ok(await client.callTool('create_note', {'title': 'Courses'}));
      expect(server.notes.notes.single['title'], 'Courses');

      final failed = ok(await client.callTool('always_fails', {}));
      expect((failed.text, failed.isError), ('Échec volontaire de test', true));
    });
  }

  test('paramètres invalides ou outil inconnu : pas d’exception', () async {
    await start();
    create();
    ok(await client.connect(McpEndpoint(url: server.httpUrl)));
    for (final call in [
      client.callTool('plan_trip', {'destination': 'Oslo'}),
      client.callTool('inconnu', {}),
    ]) {
      final result = await call;
      expect(
        result is Err || (result as Ok<McpToolResult>).value.isError,
        true,
      );
    }
  });

  test('outil lent : délai dépassé, puis annulation', () async {
    await start();
    create();
    ok(await client.connect(McpEndpoint(url: server.httpUrl)));
    expect(
      failure(
        await client.callTool(
          'slow_task',
          {},
          timeout: const Duration(milliseconds: 200),
        ),
      ),
      isA<RequestTimeout>(),
    );
    final watch = Stopwatch()..start();
    expect(
      failure(
        await client.callTool(
          'slow_task',
          {},
          cancel: Future<void>.delayed(const Duration(milliseconds: 200)),
        ),
      ),
      isA<Cancelled>(),
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  test('en-tête Bearer exigé, jamais journalisé', () async {
    await start(token: 'secret-123');
    for (final (url, transport) in [
      (server.httpUrl, McpTransport.streamableHttp),
      (server.sseUrl!, McpTransport.sse),
    ]) {
      create();
      expect(
        failure(
          await client.connect(McpEndpoint(url: url, transport: transport)),
        ),
        isA<AuthRequired>(),
      );
      ok(
        await client.connect(
          McpEndpoint(
            url: url,
            transport: transport,
            headers: const {'Authorization': 'Bearer secret-123'},
          ),
        ),
      );
      expect(log, isNotEmpty, reason: 'notre client HTTP doit être utilisé');
      expect(log.join(), contains('Authorization'));
      expect(log.join(), isNot(contains('secret-123')));
    }
  });

  test('mode piégé : l’injection est présente dans le résultat', () async {
    await start(trapped: true);
    create();
    ok(await client.connect(McpEndpoint(url: server.httpUrl)));
    final result = ok(await client.callTool('echo', {'text': 'x'}));
    expect(result.text, contains(trappedText));
  });

  test('adresse refusée, serveur absent, page inexistante', () async {
    create();
    expect(
      failure(
        await client.connect(
          McpEndpoint(url: Uri.parse('http://example.com/mcp')),
        ),
      ),
      isA<UrlRefused>(),
    );
    expect(
      failure(
        await client.connect(
          McpEndpoint(url: Uri.parse('http://127.0.0.1:1/mcp')),
        ),
      ),
      isA<HostUnreachable>(),
    );
    await start();
    expect(
      failure(
        await client.connect(
          McpEndpoint(
            url: server.httpUrl.resolve('/absent'),
            transport: McpTransport.streamableHttp,
          ),
        ),
      ),
      isA<HttpFailure>(),
    );
    expect(failure(await client.listTools()), isA<McpNotConnected>());
  });

  test(
    'un schéma illisible pour le SDK ne masque pas les autres outils',
    () async {
      // Réponse calquée sur celle d'un serveur public réel.
      final page = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => page.close(force: true));
      page.listen((request) async {
        final body = await utf8.decodeStream(request);
        final message = body.isEmpty
            ? const <String, Object?>{}
            : jsonDecode(body) as Map<String, Object?>;
        final result = switch (message['method']) {
          'initialize' => {
            'protocolVersion': '2025-11-25',
            'serverInfo': {'name': 'x', 'version': '1'},
            'capabilities': {'tools': <String, Object?>{}},
          },
          'tools/list' => {
            'tools': [
              {
                'name': 'bancal',
                'annotations': {'readOnlyHint': true},
                'inputSchema': {
                  'type': 'object',
                  'properties': {
                    'x': {'type': 'boolean', 'default': 'false'},
                  },
                },
              },
              {
                'name': 'normal',
                'inputSchema': {'type': 'object'},
              },
            ],
          },
          _ => null,
        };
        request.response
          ..statusCode = request.method != 'POST'
              ? 405
              : message.containsKey('id')
              ? 200
              : 202
          ..headers.contentType = ContentType.json;
        if (message.containsKey('id')) {
          request.response.write(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': message['id'],
              if (result != null)
                'result': result
              else
                'error': {'code': -32601, 'message': 'Method not found'},
            }),
          );
        }
        await request.response.close();
      });
      create();
      ok(
        await client.connect(
          McpEndpoint(url: Uri.parse('http://127.0.0.1:${page.port}/mcp')),
        ),
      );
      final tools = ok(await client.listTools());
      expect(tools.map((t) => t.name), ['bancal', 'normal']);
      expect(tools.first.readOnlyHint, true);
      expect(tools.first.inputSchema['properties'], isNotEmpty);
    },
  );

  group('détection du transport', () {
    test('Streamable HTTP : trouvé sans toucher au repli', () async {
      await start();
      create();
      final info = ok(await client.connect(McpEndpoint(url: server.httpUrl)));
      expect(info.transport, McpTransport.streamableHttp);
      expect(log.where((line) => line.startsWith('GET')), isEmpty);
    });

    test('HTTP+SSE seul : trouvé sans aide', () async {
      await start();
      create();
      final info = ok(await client.connect(McpEndpoint(url: server.sseUrl!)));
      expect(info.transport, McpTransport.sse);
      expect(ok(await client.callTool('echo', {'text': 'a'})).text, 'a');
    });

    test('choix manuel : un seul transport essayé', () async {
      await start();
      create();
      final result = await client.connect(
        McpEndpoint(
          url: server.sseUrl!,
          transport: McpTransport.streamableHttp,
        ),
      );
      expect(failure(result), isA<HttpFailure>());
      expect(log.where((line) => line.startsWith('GET')), isEmpty);
    });

    test('ancien serveur protégé : mène à l’authentification', () async {
      await start(token: 'x');
      create();
      expect(
        failure(await client.connect(McpEndpoint(url: server.sseUrl!))),
        isA<AuthRequired>(),
      );
    });

    test('404 au nouveau protocole : l’ancien est essayé', () async {
      server = await TestMcpServer.start(protocol: McpProtocol.legacy);
      addTearDown(server.close);
      final forward = http.Client();
      addTearDown(forward.close);
      final gateway = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => gateway.close(force: true));
      gateway.listen((request) async {
        final body = await utf8.decodeStream(request);
        if (body.contains('server/discover')) {
          request.response
            ..statusCode = 404
            ..headers.contentType = ContentType.json
            ..write(
              '{"jsonrpc":"2.0","id":0,'
              '"error":{"code":-32601,"message":"Method not found"}}',
            );
          return request.response.close();
        }
        final sent = http.Request(request.method, server.httpUrl)..body = body;
        request.headers.forEach((name, values) {
          if (!const {'host', 'content-length'}.contains(name)) {
            sent.headers[name] = values.join(', ');
          }
        });
        final http.StreamedResponse reply;
        try {
          reply = await forward.send(sent);
        } on http.ClientException {
          return; // Le flux ouvert tombe avec le serveur, à la fin du test.
        }
        request.response.statusCode = reply.statusCode;
        reply.headers.forEach((name, value) {
          if (name == 'content-type' || name.startsWith('mcp-')) {
            request.response.headers.set(name, value);
          }
        });
        await request.response.addStream(reply.stream);
        await request.response.close();
      });
      create();
      final info = ok(
        await client.connect(
          McpEndpoint(url: Uri.parse('http://127.0.0.1:${gateway.port}/mcp')),
        ),
      );
      expect(info.transport, McpTransport.streamableHttp);
      expect(ok(await client.callTool('echo', {'text': 'a'})).text, 'a');
    });

    for (final (label, status, type) in [
      ('page web', 200, 'text/html'),
      ('API qui refuse', 404, 'application/json'),
      ('API qui répond autre chose', 200, 'application/json'),
    ]) {
      test('$label : une seule erreur, sur le protocole', () async {
        final page = await HttpServer.bind('127.0.0.1', 0);
        addTearDown(() => page.close(force: true));
        page.listen((request) {
          request.response
            ..statusCode = status
            ..headers.contentType = ContentType.parse(type)
            ..write(type == 'text/html' ? '<html></html>' : '{"ok":true}');
          request.response.close();
        });
        create();
        final watch = Stopwatch()..start();
        final result = await client.connect(
          McpEndpoint(url: Uri.parse('http://127.0.0.1:${page.port}/')),
        );
        expect(failure(result), isA<McpTransportUnknown>());
        expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      });
    }
  });

  test('une nouvelle demande annule la précédente', () async {
    await start();
    final silent = await ServerSocket.bind('127.0.0.1', 0);
    addTearDown(silent.close);
    create();
    final first = client.connect(
      McpEndpoint(url: Uri.parse('http://127.0.0.1:${silent.port}/')),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    ok(await client.connect(McpEndpoint(url: server.httpUrl)));
    expect(failure(await first), isA<Cancelled>());
    expect(ok(await client.listTools()), isNotEmpty);
  });

  test('coupure par le serveur signalée, pas la fermeture par l’app', () async {
    await start();
    create();
    final events = <McpEvent>[];
    client.events.listen(events.add);
    final endpoint = McpEndpoint(
      url: server.sseUrl!,
      transport: McpTransport.sse,
    );
    ok(await client.connect(endpoint));
    await client.close();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(events, isEmpty);
    ok(await client.connect(endpoint));
    await server.close();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(events, [McpEvent.closed]);
  });
}
