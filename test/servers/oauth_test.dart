import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/logging/app_logger.dart';
import 'package:hubwren/core/network/app_http_client.dart';
import 'package:hubwren/core/network/logging_http_client.dart';
import 'package:hubwren/features/servers/data/mcp_dart_client.dart';
import 'package:hubwren/features/servers/data/oauth/loopback_authorizer.dart';
import 'package:hubwren/features/servers/data/oauth/mcp_oauth.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/server_auth.dart';
import 'package:mcp_test_server/mcp_test_server.dart';

import '../support/fakes.dart';

/// Joue le navigateur : suit la page d'autorisation jusqu'à son retour.
class FakeBrowser implements Authorizer {
  int opened = 0;
  Map<String, String> tamper = const {};
  AppFailure? failure;

  @override
  Uri get defaultRedirect => Uri.parse('http://127.0.0.1:9/oauth/callback');

  @override
  Future<Uri> prepareRedirect({Uri? preferred}) async =>
      preferred ?? defaultRedirect;

  @override
  Future<Uri> authorize(Uri authorizationUrl, {Future<void>? cancel}) async {
    opened++;
    if (failure case final failure?) throw failure;
    final client = HttpClient();
    final request = await client.getUrl(authorizationUrl)
      ..followRedirects = false;
    final response = await request.close();
    client.close();
    final location = response.headers.value('location');
    // Page d'erreur : l'utilisateur ne peut que renoncer.
    if (location == null) throw const Cancelled();
    final target = Uri.parse(location);
    return target.replace(
      queryParameters: {...target.queryParameters, ...tamper},
    );
  }
}

/// Coupe le réseau pour certaines demandes, comme Android en arrière-plan.
class _Flaky extends http.BaseClient {
  _Flaky(this._inner, this._cut);

  final http.Client _inner;
  final bool Function(http.BaseRequest request) _cut;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (_cut(request)) throw const SocketException('Failed host lookup');
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

void main() {
  late TestMcpServer server;
  late FakeBrowser browser;
  late FakeSecretStore secrets;
  late McpOAuth oauth;
  late McpDartClient client;
  late DateTime now;
  final log = <String>[];

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw TestFailure('$failure'),
  };
  AppFailure failure<T>(Result<T> result) => (result as Err<T>).failure;

  http.Client httpClient() => LoggingHttpClient(
    AppLogger(write: log.add).debug,
    inner: AppHttpClient(),
  );

  Future<void> start({Uri? issuer, bool withOAuth = true}) async {
    server = await TestMcpServer.start(withOAuth: withOAuth, issuerUrl: issuer);
    addTearDown(server.close);
    log.clear();
    now = DateTime.now();
    browser = FakeBrowser();
    secrets = FakeSecretStore();
    oauth = McpOAuth(
      secrets: secrets,
      authorizer: browser,
      httpClient: httpClient,
      now: () => now,
    );
    client = McpDartClient(
      httpClient: (url) => OAuthHttpClient(
        inner: httpClient(),
        auth: oauth,
        serverId: 's1',
        serverUrl: url,
      ),
    );
    addTearDown(client.close);
  }

  Future<Result<McpServerInfo>> connect() =>
      client.connect(McpEndpoint(url: server.httpUrl));
  Future<Result<void>> signIn({Set<String> trusted = const {}}) =>
      oauth.signIn('s1', server.httpUrl, trustedHosts: trusted);
  int count(String step) =>
      server.oauth!.steps.where((done) => done == step).length;

  test('parcours complet, puis appel d’un outil', () async {
    await start();
    expect(failure(await connect()), isA<AuthRequired>());
    expect(browser.opened, 0, reason: 'jamais sans action de l’utilisateur');
    ok(await signIn());
    expect(server.oauth!.steps, ['metadata', 'register', 'authorize', 'token']);
    ok(await connect());
    expect(ok(await client.callTool('echo', {'text': 'ok'})).text, 'ok');
    expect(ok(await oauth.isSignedIn('s1')), true);
    expect(browser.opened, 1);
  });

  test('serveur ouvert : rien à autoriser', () async {
    await start(withOAuth: false);
    ok(await signIn());
    expect(browser.opened, 0);
    expect(secrets.values, isEmpty);
  });

  test('l’enregistrement est réutilisé, puis refait s’il est oublié', () async {
    await start();
    ok(await signIn());
    ok(await signIn());
    expect(count('register'), 1);
    server.oauth!.forgetClients();
    expect(failure(await signIn()), isA<Cancelled>());
    ok(await signIn());
    expect(count('register'), 2);
  });

  test(
    'sans enregistrement automatique : identifiant saisi à la main',
    () async {
      await start();
      server.oauth!.offersRegistration = false;
      expect(failure(await signIn()), isA<OAuthClientNeeded>());
      server.oauth!.addClient('mon-app', '${browser.defaultRedirect}');
      ok(await oauth.saveClientId('s1', 'mon-app'));
      ok(await signIn());
      ok(await connect());
      ok(await oauth.signOut('s1'));
      expect(ok(await oauth.readClientId('s1')), 'mon-app');
      ok(await oauth.saveClientId('s1', ''));
      expect(secrets.values, isEmpty);
    },
  );

  test('PKCE absent, métadonnées absentes : échecs distincts', () async {
    await start();
    server.oauth!.offersPkce = false;
    expect(failure(await signIn()), isA<OAuthUnsafe>());
    await server.oauth!.close();
    expect(failure(await signIn()), isA<HostUnreachable>());

    final protected = await TestMcpServer.start(token: 'x');
    addTearDown(protected.close);
    expect(
      failure(await oauth.signIn('s2', protected.httpUrl)),
      isA<OAuthNotOffered>(),
    );
    expect(browser.opened, 0);
  });

  test('autre site de connexion : nommé, et rien n’est ouvert', () async {
    await start(issuer: Uri.parse('https://auth.example'));
    expect(
      failure(await signIn()),
      isA<OAuthHostUntrusted>().having((f) => f.host, 'hôte', 'auth.example'),
    );
    expect(browser.opened, 0);
  });

  test('state ou émetteur falsifié, refus, annulation : aucun jeton', () async {
    await start();
    for (final (tamper, expected) in [
      ({'state': 'faux'}, isA<AuthRequired>()),
      ({'iss': 'https://pirate.example'}, isA<AuthRequired>()),
      ({'error': 'access_denied'}, isA<Cancelled>()),
    ]) {
      browser.tamper = tamper;
      expect(failure(await signIn()), expected);
    }
    browser.failure = const Cancelled();
    expect(failure(await signIn()), isA<Cancelled>());
    expect(count('token'), 0);
    expect(ok(await oauth.isSignedIn('s1')), false);
  });

  test('réseau absent un instant au retour : l’échange est refait', () async {
    await start();
    var cuts = 2;
    oauth = McpOAuth(
      secrets: secrets,
      authorizer: browser,
      httpClient: () => _Flaky(
        httpClient(),
        (request) => request.url.path.contains('token') && cuts-- > 0,
      ),
    );
    ok(await oauth.signIn('s1', server.httpUrl));
    expect(cuts, -1);
    expect(browser.opened, 1);
    expect(ok(await oauth.isSignedIn('s1')), isTrue);
  });

  test('jeton près d’expirer : renouvelé avant l’envoi', () async {
    await start();
    ok(await signIn());
    ok(await connect());
    now = now.add(const Duration(minutes: 59, seconds: 30));
    ok(await client.callTool('echo', {'text': 'a'}));
    expect(count('refresh'), 1);
    ok(await client.callTool('echo', {'text': 'a'}));
    expect(count('refresh'), 1);
    expect(browser.opened, 1);
  });

  test(
    'jeton refusé : un seul renouvellement pour des appels simultanés',
    () async {
      await start();
      ok(await signIn());
      ok(await connect());
      server.oauth!.expireAccessTokens();
      final results = await Future.wait([
        for (var i = 0; i < 5; i++) client.callTool('echo', {'text': '$i'}),
      ]);
      expect(results.map((r) => ok(r).text), ['0', '1', '2', '3', '4']);
      expect(count('refresh'), 1);
    },
  );

  test('accès révoqué : reconnexion requise, jetons effacés', () async {
    await start();
    ok(await signIn());
    ok(await connect());
    server.oauth!.revokeEverything();
    expect(
      failure(await client.callTool('echo', {'text': 'a'})),
      isA<AuthRequired>(),
    );
    expect(ok(await oauth.isSignedIn('s1')), false);
    expect(count('refresh'), 0);
  });

  test('service de connexion en panne : jetons gardés', () async {
    await start();
    ok(await signIn());
    ok(await connect());
    await server.oauth!.close();
    now = now.add(const Duration(hours: 2));
    expect(
      failure(await client.callTool('echo', {'text': 'a'})),
      isA<HostUnreachable>(),
    );
    expect(ok(await oauth.isSignedIn('s1')), true);
  });

  test('déconnexion : révoqué chez le service, coffre vidé', () async {
    await start();
    ok(await signIn());
    ok(await oauth.signOut('s1'));
    expect(count('revoke'), 1);
    expect(secrets.values, isEmpty);
    expect(failure(await connect()), isA<AuthRequired>());
  });

  test('le jeton ne part jamais vers une autre adresse', () async {
    await start();
    ok(await signIn());
    final other = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => other.close(force: true));
    final received = <String?>[];
    other.listen((request) {
      received.add(request.headers.value('authorization'));
      request.response.statusCode = 404;
      request.response.close();
    });
    // La fiche pointe désormais ailleurs.
    await client.connect(
      McpEndpoint(url: Uri.parse('http://127.0.0.1:${other.port}/mcp')),
    );
    expect(received, isNotEmpty);
    expect(received.toSet(), {null});
  });

  test('aucun jeton dans le journal', () async {
    await start();
    ok(await signIn());
    ok(await connect());
    server.oauth!.expireAccessTokens();
    ok(await client.callTool('echo', {'text': 'a'}));
    final access = secrets.values[SecretKey.oauthAccess('s1')]!.reveal();
    final token = RegExp('"token":"([^"]+)"').firstMatch(access)![1]!;
    final refresh = secrets.values[SecretKey.oauthRefresh('s1')]!.reveal();
    expect(log, isNotEmpty);
    expect(log.join(), isNot(contains(token)));
    expect(log.join(), isNot(contains(refresh)));
    expect(log.join(), isNot(contains('code=')));
  });

  group('retour sur le téléphone', () {
    test('attend le retour de l’app au premier plan', () async {
      final front = Completer<void>();
      final authorizer = LoopbackAuthorizer(
        doneMessage: () => 'fini',
        open: (_) async => true,
        foreground: () => front.future,
      );
      final redirect = await authorizer.prepareRedirect();
      Uri? returned;
      final done = authorizer
          .authorize(Uri.parse('https://x.example'))
          .then((uri) => returned = uri);
      final page = await http.get(redirect.replace(query: 'code=c&state=s'));
      expect(page.body, 'fini');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(returned, isNull);
      front.complete();
      expect((await done).queryParameters['code'], 'c');
    });

    test('garde le même port, et l’annulation libère l’attente', () async {
      final authorizer = LoopbackAuthorizer(
        doneMessage: () => 'fini',
        open: (_) async => true,
      );
      final first = await authorizer.prepareRedirect();
      expect(await authorizer.prepareRedirect(preferred: first), first);
      await expectLater(
        authorizer.authorize(
          Uri.parse('https://x.example'),
          cancel: Future<void>.delayed(const Duration(milliseconds: 50)),
        ),
        throwsA(isA<Cancelled>()),
      );
    });
  });
}
