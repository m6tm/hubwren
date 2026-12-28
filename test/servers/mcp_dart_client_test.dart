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

/// Joue le navigateur : suit la page d'autorisation jusqu'à son retour.
class FakeBrowser implements McpAuthorizer {
  int opened = 0;
  Map<String, String> tamper = const {};

  @override
  Future<Uri> prepareRedirect() async =>
      Uri.parse('http://127.0.0.1:9/oauth/callback');

  @override
  Future<Uri> authorize(Uri authorizationUrl) async {
    opened++;
    final client = HttpClient();
    final request = await client.getUrl(authorizationUrl)
      ..followRedirects = false;
    final response = await request.close();
    client.close();
    final target = Uri.parse(response.headers.value('location')!);
    return target.replace(
      queryParameters: {...target.queryParameters, ...tamper},
    );
  }
}

void main() {
  late TestMcpServer server;
  late McpDartClient client;
  late FakeBrowser browser;
  final log = <String>[];

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw TestFailure('$failure'),
  };
  AppFailure failure<T>(Result<T> result) => (result as Err<T>).failure;

  void create({bool withBrowser = false}) {
    log.clear();
    browser = FakeBrowser();
    client = McpDartClient(
      httpClient: () => LoggingHttpClient(
        log.add,
        inner: http.Client(),
        withHeaderNames: true,
      ),
      authorizer: withBrowser ? browser : null,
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
      expect(ok(await client.listPrompts()).single.name, 'summarize');
      expect(
        '${ok(await client.readResource('test://welcome'))}',
        contains('Bienvenue'),
      );
      expect(
        '${ok(await client.getPrompt('summarize', arguments: {'topic': 'MCP'}))}',
        contains('Résume ce sujet : MCP'),
      );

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
      failure(await client.connect(McpEndpoint(url: server.sseUrl!))),
      isA<HttpFailure>(),
    );
    expect(failure(await client.listTools()), isA<McpNotConnected>());
  });

  test(
    'un schéma illisible pour le SDK ne masque pas les autres outils',
    () async {
      // Réponse calquée sur celle d'un serveur public réel.
      final http = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => http.close(force: true));
      http.listen((request) async {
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
          McpEndpoint(url: Uri.parse('http://127.0.0.1:${http.port}/mcp')),
        ),
      );
      final tools = ok(await client.listTools());
      expect(tools.map((t) => t.name), ['bancal', 'normal']);
      expect(tools.first.readOnlyHint, true);
      expect(tools.first.inputSchema['properties'], isNotEmpty);
    },
  );

  group('OAuth', () {
    test('serveur ouvert : aucune connexion demandée', () async {
      await start();
      create(withBrowser: true);
      ok(await client.connect(McpEndpoint(url: server.httpUrl)));
      expect(browser.opened, 0);
    });

    test('découverte, enregistrement, autorisation, jeton, appel', () async {
      await start(withOAuth: true);
      create(withBrowser: true);
      ok(await client.connect(McpEndpoint(url: server.httpUrl)));
      expect(server.oauth!.steps, [
        'metadata',
        'register',
        'authorize',
        'token',
      ]);
      expect(browser.opened, 1);
      expect(ok(await client.callTool('echo', {'text': 'ok'})).text, 'ok');
      // Une reconnexion réutilise le jeton.
      ok(await client.connect(McpEndpoint(url: server.httpUrl)));
      expect(browser.opened, 1);
    });

    test('jeton expiré : une reconnexion redemande l’accord', () async {
      await start(withOAuth: true);
      create(withBrowser: true);
      ok(await client.connect(McpEndpoint(url: server.httpUrl)));
      server.oauth!.expireAccessTokens();
      expect(
        failure(await client.callTool('echo', {'text': 'x'})),
        isA<AuthRequired>(),
      );
      ok(await client.connect(McpEndpoint(url: server.httpUrl)));
      expect(browser.opened, 2);
    });

    test('hôte d’autorisation étranger : nommé à l’utilisateur', () async {
      // Vu depuis une adresse publique, l'émetteur local est un autre hôte.
      await start(withOAuth: true, issuer: Uri.parse('https://auth.example'));
      create(withBrowser: true);
      final result = await client.connect(McpEndpoint(url: server.httpUrl));
      expect(
        failure(result),
        isA<OAuthHostUntrusted>().having((f) => f.host, 'hôte', 'auth.example'),
      );
      expect(browser.opened, 0);
    });

    test('state ou émetteur falsifié : refusé sans échange du code', () async {
      await start(withOAuth: true);
      for (final tamper in [
        {'state': 'faux'},
        {'iss': 'https://pirate.example'},
      ]) {
        create(withBrowser: true);
        browser.tamper = tamper;
        expect(
          failure(await client.connect(McpEndpoint(url: server.httpUrl))),
          isA<AuthRequired>(),
        );
      }
      expect(server.oauth!.steps, isNot(contains('token')));
    });
  });
}
