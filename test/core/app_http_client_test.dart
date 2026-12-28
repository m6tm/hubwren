import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/network/app_http_client.dart';
import 'package:hubwren/core/network/network_exception.dart';
import 'package:hubwren/features/ai_providers/data/claude_provider.dart';
import 'package:hubwren/features/ai_providers/data/gemini_provider.dart';
import 'package:hubwren/features/ai_providers/data/openai_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

Matcher failsWith<T extends AppFailure>() => throwsA(
  isA<NetworkException>().having((e) => e.failure, 'failure', isA<T>()),
);

void main() {
  final sent = <http.BaseRequest>[];
  setUp(sent.clear);

  /// Répond par une redirection pour chaque adresse de [redirects].
  AppHttpClient client(
    Map<String, String> redirects, {
    Set<String>? allowedHosts,
  }) => AppHttpClient(
    allowedHosts: allowedHosts,
    inner: MockClient((request) async {
      sent.add(request);
      final to = redirects['${request.url}'];
      return to == null
          ? http.Response('ok', 200)
          : http.Response('', 302, headers: {'location': to});
    }),
  );

  const headers = {'Authorization': 'Bearer x', 'X-Perso': 'y', 'Accept': 'a'};

  test('s’identifie et refuse HTTP vers internet', () async {
    await client({}).get(Uri.parse('https://a.example/'));
    expect(sent.single.headers['user-agent'], startsWith('Hubwren/'));
    await expectLater(
      client({}).get(Uri.parse('http://a.example/')),
      failsWith<UrlRefused>(),
    );
    expect(sent, hasLength(1));
  });

  test('redirection HTTPS → HTTP refusée, même vers le réseau local', () async {
    for (final to in ['http://a.example/', 'http://192.168.1.2/']) {
      await expectLater(
        client({'https://a.example/': to}).get(Uri.parse('https://a.example/')),
        failsWith<RedirectRefused>(),
      );
    }
    expect(sent, hasLength(2));
  });

  test('même hôte : en-têtes gardés ; autre hôte : retirés', () async {
    await client({
      'https://a.example/1': '/2',
      'https://a.example/2': 'https://b.example/3',
    }).get(Uri.parse('https://a.example/1'), headers: headers);
    expect(sent.map((r) => '${r.url}').last, 'https://b.example/3');
    expect(sent[1].headers['Authorization'], 'Bearer x');
    expect(sent[2].headers.keys.map((k) => k.toLowerCase()).toSet(), {
      'accept',
      'user-agent',
    });
  });

  test(
    'boucle de redirections arrêtée ; envoi de données non rejoué',
    () async {
      final loop = client({'https://a.example/': 'https://a.example/'});
      await expectLater(
        loop.get(Uri.parse('https://a.example/')),
        failsWith<RedirectRefused>(),
      );
      expect(sent, hasLength(6));
      final response = await loop.post(Uri.parse('https://a.example/'));
      expect(response.statusCode, 302);
    },
  );

  test('liste d’hôtes : aucun autre, même par redirection', () async {
    final ai = client(
      {'https://a.example/': 'https://b.example/'},
      allowedHosts: {'a.example'},
    );
    await expectLater(
      ai.get(Uri.parse('https://b.example/')),
      failsWith<UrlRefused>(),
    );
    await expectLater(
      ai.get(Uri.parse('https://a.example/')),
      failsWith<UrlRefused>(),
    );
    expect(sent.map((r) => r.url.host), ['a.example']);
  });

  for (final (name, create, host) in [
    ('Claude', ClaudeProvider.new, 'api.anthropic.com'),
    ('OpenAI', OpenAiProvider.new, 'api.openai.com'),
    ('Gemini', GeminiProvider.new, 'generativelanguage.googleapis.com'),
  ]) {
    test('$name n’est joint que sur son hôte officiel', () async {
      final provider = create(
        readKey: () async => const Ok(Secret('cle-secrete')),
        client: MockClient((request) async {
          sent.add(request);
          return http.Response(
            '',
            302,
            headers: {'location': 'https://vol.example/'},
          );
        }),
      );
      await provider
          .send(const LlmRequest(model: 'm', messages: [LlmUserMessage('a')]))
          .toList();
      expect(await provider.listModels(), isA<Err<Object?>>());
      expect(sent.map((r) => r.url.host), [host, host]);
      expect(sent.map((r) => '${r.url}').join(), isNot(contains('cle-secr')));
    });
  }

  test('délai dépassé, annulation, serveur absent', () async {
    final server = await HttpServer.bind('127.0.0.1', 0);
    final url = Uri.parse('http://127.0.0.1:${server.port}/');
    server.listen((_) {}); // Ne répond jamais.
    await expectLater(
      AppHttpClient(responseTimeout: const Duration(milliseconds: 100))
          .get(url),
      failsWith<RequestTimeout>(),
    );
    final abort = Completer<void>();
    final pending = AppHttpClient().send(
      http.AbortableRequest('GET', url, abortTrigger: abort.future),
    );
    abort.complete();
    await expectLater(pending, failsWith<Cancelled>());
    await server.close(force: true);
    await expectLater(AppHttpClient().get(url), failsWith<HostUnreachable>());
  });

  test('certificat non reconnu', () async {
    expect(
      networkFailure(const HandshakeException('CERTIFICATE_VERIFY_FAILED')),
      isA<TlsFailure>(),
    );
    expect(
      networkFailure(
        const SocketException('', osError: OSError('unreachable', 101)),
      ),
      isA<NetworkOffline>(),
    );
  });
}
