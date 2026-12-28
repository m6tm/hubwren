import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/logging/app_logger.dart';
import 'package:hubwren/core/logging/redactor.dart';
import 'package:hubwren/core/network/app_http_client.dart';
import 'package:hubwren/core/network/logging_http_client.dart';

void main() {
  const secret = 'S3cr3tValeur42';

  for (final line in [
    'Authorization: Bearer $secret',
    'authorization: Basic $secret==',
    'Authorization: $secret',
    'X-API-Key: $secret',
    'x-goog-api-key=$secret',
    'Cookie: a=1; session=$secret',
    'Set-Cookie: sid=$secret; HttpOnly',
    'clé sk-ant-api03-$secret refusée',
    'clé AIza$secret refusée',
    'jeton Bearer $secret expiré',
    'https://a.b/cb?code=$secret&state=x',
    'https://a.b/cb?state=x&token=$secret',
    'https://a.b/cb#access_token=$secret',
    'grant_type=refresh_token&refresh_token=$secret',
    'client_secret=$secret',
    '{"access_token":"$secret","n":1}',
    '{"refresh_token" : "a\\"$secret"}',
    '{"client_secret":"$secret',
    '{"headers":{"Authorization":"Bearer $secret"}}',
    '{"x-api-key":"$secret"}',
  ]) {
    test('masque : ${line.replaceAll(secret, '…')}', () {
      expect(Redactor.text(line), isNot(contains(secret)));
      expect(Redactor.text(line), contains('***'));
    });
  }

  test('laisse intact ce qui n’est pas secret', () {
    for (final line in [
      'POST https://api.example.com/mcp → 200 (12 ms)',
      '{"code":-32601,"message":"Method not found"}',
      'Le code postal est 75001',
      'Outil get_token_count introuvable',
    ]) {
      expect(Redactor.text(line), line);
    }
  });

  test('JSON imbriqué : champs sensibles et secrets reconnus', () {
    final masked = Redactor.json({
      'title': 'Pain',
      'password': secret,
      'auth': {'user': 'a', 'x': secret},
      'list': [
        'sk-$secret',
        {'api_key': secret},
      ],
      'count': 3,
    });
    expect(jsonEncode(masked), isNot(contains(secret)));
    expect(masked, containsPair('title', 'Pain'));
    expect(masked, containsPair('count', 3));
  });

  test('Secret et AppFailure ne révèlent rien en s’affichant', () {
    expect('${const Secret(secret)}', '***');
    expect('${{'k': const Secret(secret)}}', isNot(contains(secret)));
    const failure = HttpFailure(400, 'Authorization: Bearer $secret');
    expect('$failure', isNot(contains(secret)));
    expect(failure.detail, isNot(contains(secret)));
  });

  test('le logger masque et respecte son niveau', () {
    final lines = <String>[];
    AppLogger(write: lines.add, minimum: LogLevel.error)
      ..debug('rien')
      ..warning('rien')
      ..error('échec', 'token=$secret');
    expect(lines, ['[error] échec : token=***']);
  });

  test('requête authentifiée : aucune trace du secret', () async {
    final server = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => server.close(force: true));
    String? received;
    server.listen((request) async {
      received = request.headers.value('authorization');
      request.response.write('ok');
      await request.response.close();
    });
    final origin = 'http://127.0.0.1:${server.port}';
    final lines = <String>[];
    final client = LoggingHttpClient(
      AppLogger(write: lines.add).debug,
      inner: AppHttpClient(),
    );
    addTearDown(client.close);
    await client.post(
      Uri.parse('$origin/mcp?token=$secret'),
      headers: {'Authorization': 'Bearer $secret'},
      body: 'corps $secret',
    );
    expect(received, 'Bearer $secret');
    expect(lines.single, contains('POST $origin/mcp'));
    expect(lines.single, contains('200'));
    expect(lines.single, isNot(contains(secret)));
    expect(lines.single.toLowerCase(), isNot(contains('authorization')));
    // Échec réseau : même règle.
    await server.close(force: true);
    await expectLater(
      client.get(Uri.parse('$origin/?token=$secret')),
      throwsA(isA<http.ClientException>()),
    );
    expect(lines.join(), isNot(contains(secret)));
  });
}
