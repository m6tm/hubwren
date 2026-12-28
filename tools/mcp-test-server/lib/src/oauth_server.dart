import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Serveur d'autorisation OAuth 2.1 de test : métadonnées (RFC 8414),
/// enregistrement dynamique (RFC 7591), PKCE S256 (RFC 7636), `resource`
/// (RFC 8707) et `iss` (RFC 9207).
///
/// Il accepte toute demande sans écran de connexion : ne jamais l'utiliser
/// pour protéger quoi que ce soit.
class TestOAuthServer {
  TestOAuthServer._(this._server, this.issuer, this.resource);

  final HttpServer _server;
  final Uri issuer;

  /// Seule ressource pour laquelle des jetons sont délivrés.
  final Uri resource;

  /// Durée annoncée des jetons d'accès.
  Duration tokenLifetime = const Duration(hours: 1);

  /// À désactiver pour imiter un service plus fermé.
  bool offersRegistration = true;
  bool offersPkce = true;

  final _random = Random.secure();
  final Map<String, List<String>> _redirectUris = {};
  final Map<String, ({String clientId, String redirectUri, String challenge})>
  _codes = {};
  final Set<String> _accessTokens = {};
  final Map<String, String> _refreshTokens = {};

  /// Étapes franchies, dans l'ordre, pour les tests.
  final List<String> steps = [];

  static Future<TestOAuthServer> start({
    required Uri resource,
    Object host = '127.0.0.1',
    int port = 0,
    Uri? issuer,
  }) async {
    final server = await HttpServer.bind(host, port);
    final oauth = TestOAuthServer._(
      server,
      issuer ?? Uri.parse('http://127.0.0.1:${server.port}'),
      resource,
    );
    server.listen(oauth._handle);
    return oauth;
  }

  bool accepts(String? authorization) =>
      authorization != null &&
      authorization.startsWith('Bearer ') &&
      _accessTokens.contains(authorization.substring(7));

  /// Rend tous les jetons d'accès invalides, comme à leur expiration.
  void expireAccessTokens() => _accessTokens.clear();

  /// Révoque l'accès, comme un utilisateur depuis le site du service.
  void revokeEverything() {
    _accessTokens.clear();
    _refreshTokens.clear();
  }

  /// Oublie les applications enregistrées.
  void forgetClients() => _redirectUris.clear();

  /// Enregistre une application à la main.
  void addClient(String clientId, String redirectUri) =>
      _redirectUris[clientId] = [redirectUri];

  Future<void> close() => _server.close(force: true);

  String _token() => base64Url
      .encode(List.generate(24, (_) => _random.nextInt(256)))
      .replaceAll('=', '');

  Future<void> _handle(HttpRequest request) async {
    try {
      switch ((request.method, request.uri.path)) {
        case ('GET', '/.well-known/oauth-authorization-server'):
          steps.add('metadata');
          _json(request, 200, {
            'issuer': issuer.toString(),
            'authorization_endpoint': issuer.resolve('/authorize').toString(),
            'token_endpoint': issuer.resolve('/token').toString(),
            if (offersRegistration)
              'registration_endpoint': issuer.resolve('/register').toString(),
            'revocation_endpoint': issuer.resolve('/revoke').toString(),
            'response_types_supported': ['code'],
            'grant_types_supported': ['authorization_code', 'refresh_token'],
            if (offersPkce) 'code_challenge_methods_supported': ['S256'],
            'token_endpoint_auth_methods_supported': ['none'],
            'authorization_response_iss_parameter_supported': true,
          });
        case ('POST', '/register'):
          steps.add('register');
          final body = jsonDecode(await utf8.decodeStream(request)) as Map;
          final clientId = 'client-${_token()}';
          _redirectUris[clientId] = [
            ...(body['redirect_uris'] as List).cast<String>(),
          ];
          _json(request, 201, {
            ...body.cast<String, Object?>(),
            'client_id': clientId,
            'token_endpoint_auth_method': 'none',
          });
        case ('GET', '/authorize'):
          _authorize(request);
        case ('POST', '/token'):
          await _exchange(request);
        case ('POST', '/revoke'):
          final form = Uri.splitQueryString(await utf8.decodeStream(request));
          steps.add('revoke');
          _refreshTokens.remove(form['token']);
          _accessTokens.remove(form['token']);
          _json(request, 200, {});
        default:
          _json(request, 404, {'error': 'not_found'});
      }
    } catch (error) {
      _json(request, 400, {'error': 'invalid_request'});
    }
  }

  void _authorize(HttpRequest request) {
    final query = request.uri.queryParameters;
    final redirectUri = query['redirect_uri'];
    if (!(_redirectUris[query['client_id']]?.contains(redirectUri) ?? false)) {
      return _json(request, 400, {'error': 'invalid_client'});
    }
    if (query['response_type'] != 'code' ||
        query['code_challenge_method'] != 'S256' ||
        query['code_challenge'] == null ||
        query['resource'] != resource.toString()) {
      return _json(request, 400, {'error': 'invalid_request'});
    }
    steps.add('authorize');
    final code = _token();
    _codes[code] = (
      clientId: query['client_id']!,
      redirectUri: redirectUri!,
      challenge: query['code_challenge']!,
    );
    final target = Uri.parse(redirectUri).replace(
      queryParameters: {
        'code': code,
        'state': ?query['state'],
        'iss': issuer.toString(),
      },
    );
    request.response
      ..statusCode = 302
      ..headers.set('location', target.toString());
    request.response.close();
  }

  Future<void> _exchange(HttpRequest request) async {
    final form = Uri.splitQueryString(await utf8.decodeStream(request));
    switch (form['grant_type']) {
      case 'authorization_code':
        final code = _codes.remove(form['code']);
        final challenge = base64Url
            .encode(sha256.convert(ascii.encode(form['code_verifier']!)).bytes)
            .replaceAll('=', '');
        if (code == null ||
            code.clientId != form['client_id'] ||
            code.redirectUri != form['redirect_uri'] ||
            code.challenge != challenge ||
            form['resource'] != resource.toString()) {
          return _json(request, 400, {'error': 'invalid_grant'});
        }
        steps.add('token');
        _issue(request, code.clientId);
      case 'refresh_token':
        final clientId = _refreshTokens.remove(form['refresh_token']);
        if (clientId == null || clientId != form['client_id']) {
          return _json(request, 400, {'error': 'invalid_grant'});
        }
        steps.add('refresh');
        _issue(request, clientId);
      default:
        _json(request, 400, {'error': 'unsupported_grant_type'});
    }
  }

  void _issue(HttpRequest request, String clientId) {
    final access = _token();
    final refresh = _token();
    _accessTokens.add(access);
    _refreshTokens[refresh] = clientId;
    _json(request, 200, {
      'access_token': access,
      'refresh_token': refresh,
      'token_type': 'Bearer',
      'expires_in': tokenLifetime.inSeconds,
    });
  }

  void _json(HttpRequest request, int status, Map<String, Object?> body) {
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..headers.set('cache-control', 'no-store')
      ..write(jsonEncode(body));
    request.response.close();
  }
}
