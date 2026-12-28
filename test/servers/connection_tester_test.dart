import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/network/app_http_client.dart';
import 'package:hubwren/features/servers/data/io_connection_tester.dart';
import 'package:hubwren/features/servers/data/mcp_dart_client.dart';
import 'package:hubwren/features/servers/domain/connection_tester.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:mcp_test_server/mcp_test_server.dart';

void main() {
  final tester = IoConnectionTester(
    (_) => McpDartClient(
      httpClient: (_) => AppHttpClient(responseTimeout: null),
      connectTimeout: const Duration(seconds: 1),
    ),
    socketTimeout: const Duration(seconds: 2),
  );

  Future<TestEvent> outcome(String url, [Map<String, String>? headers]) =>
      tester
          .run(McpEndpoint(url: Uri.parse(url), headers: headers ?? const {}))
          .last;

  Matcher failsAt<T extends AppFailure>(TestStep step) => isA<TestFailed>()
      .having((e) => e.step, 'étape', step)
      .having((e) => e.failure, 'échec', isA<T>());

  test('succès : étapes et résumé', () async {
    final server = await TestMcpServer.start();
    addTearDown(server.close);
    final events = await tester.run(McpEndpoint(url: server.httpUrl)).toList();
    expect(events.whereType<TestStarted>().map((e) => e.step), [
      TestStep.address,
      TestStep.network,
      TestStep.protocol,
      TestStep.content,
    ]);
    final done = events.last as TestSucceeded;
    expect(done.server.name, 'hubwren-test-server');
    expect(done.server.transport, McpTransport.streamableHttp);
    expect((done.tools, done.resources, done.prompts), (6, 2, 1));
  });

  test('HTTP public refusé', () async {
    expect(
      await outcome('http://a.example/mcp'),
      failsAt<UrlRefused>(TestStep.address),
    );
  });

  test('injoignable', () async {
    expect(
      await outcome('http://127.0.0.1:1/mcp'),
      failsAt<HostUnreachable>(TestStep.network),
    );
  });

  test('authentification refusée', () async {
    final server = await TestMcpServer.start(token: 'bon');
    addTearDown(server.close);
    expect(
      await outcome('${server.httpUrl}', {'Authorization': 'Bearer faux'}),
      failsAt<AuthRequired>(TestStep.auth),
    );
  });

  test('pas du MCP', () async {
    final server = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) {
      request.response.write('bonjour');
      request.response.close();
    });
    expect(
      await outcome('http://127.0.0.1:${server.port}/'),
      failsAt<McpTransportUnknown>(TestStep.protocol),
    );
  });

  test('serveur trop lent', () async {
    final server = await ServerSocket.bind('127.0.0.1', 0);
    addTearDown(server.close);
    server.listen((_) {});
    expect(
      await outcome('http://127.0.0.1:${server.port}/'),
      failsAt<RequestTimeout>(TestStep.protocol),
    );
  });

  test('certificat non reconnu', () async {
    // Certificat jetable, créé pour ce test.
    final folder = Directory.systemTemp.createTempSync('hubwren');
    addTearDown(() => folder.deleteSync(recursive: true));
    final made = await Process.run('openssl', [
      ...['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '1'],
      ...['-subj', '/CN=localhost'],
      ...['-keyout', '${folder.path}/k.pem', '-out', '${folder.path}/c.pem'],
    ]);
    expect(made.exitCode, 0, reason: '${made.stderr}');
    final server = await HttpServer.bindSecure(
      'localhost',
      0,
      SecurityContext()
        ..useCertificateChain('${folder.path}/c.pem')
        ..usePrivateKey('${folder.path}/k.pem'),
    );
    addTearDown(() => server.close(force: true));
    server.listen((_) {}, onError: (_) {});
    expect(
      await outcome('https://localhost:${server.port}/mcp'),
      failsAt<TlsFailure>(TestStep.security),
    );
  });

  test('arrêter l’écoute arrête le test', () async {
    final server = await ServerSocket.bind('127.0.0.1', 0);
    addTearDown(server.close);
    server.listen((_) {});
    final events = <TestEvent>[];
    final connecting = Completer<void>();
    final running = tester
        .run(McpEndpoint(url: Uri.parse('http://127.0.0.1:${server.port}/')))
        .listen((event) {
          events.add(event);
          if (event case TestStarted(step: TestStep.protocol)) {
            connecting.complete();
          }
        });
    await connecting.future;
    await running.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(events.whereType<TestFailed>(), isEmpty);
  });
}
