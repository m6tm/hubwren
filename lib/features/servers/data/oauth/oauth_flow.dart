import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mcp_dart/mcp_dart.dart' as sdk;

import '../../../../core/errors/result.dart';
import '../../../../core/network/network_exception.dart';
import '../../domain/server_auth.dart';
import 'oauth_credentials.dart';

/// Ce qu'une autorisation réussie donne à garder.
typedef OAuthGrant = ({
  OAuthClientInfo client,
  OAuthAccess access,
  String? refreshToken,
});

/// Un parcours d'autorisation complet.
///
/// Le SDK s'occupe de la découverte, de l'enregistrement, de PKCE, de `state`
/// et de l'échange du code. Il garde pour lui l'identité obtenue et les points
/// d'accès, nécessaires au renouvellement : [_Witness] les relève au passage.
class OAuthFlow {
  OAuthFlow({
    required this._url,
    required this._authorizer,
    required this._httpClient,
    required this._trustedHosts,
    required this._now,
    this._cancel,
  });

  final Uri _url;
  final Authorizer _authorizer;
  final http.Client Function() _httpClient;
  final Set<String> _trustedHosts;
  final DateTime Function() _now;
  final Future<void>? _cancel;

  /// Rend `null` si le serveur n'exige rien. Lève un [AppFailure] ou une erreur
  /// réseau.
  Future<OAuthGrant?> run(OAuthClientInfo? known) async {
    final redirect = await _authorizer.prepareRedirect(
      preferred: known?.redirectUri,
    );
    // Un enregistrement automatique ne vaut que pour son adresse de retour.
    final reused =
        known != null && (known.manual || known.redirectUri == redirect)
        ? known
        : null;
    try {
      return await _attempt(redirect, reused);
    } on _StaleClient {
      return _attempt(await _authorizer.prepareRedirect(), null);
    }
  }

  Future<OAuthGrant?> _attempt(Uri redirect, OAuthClientInfo? reused) async {
    final provider = _CodeFlow(redirect, reused);
    final witness = _Witness(_httpClient());
    String? untrustedHost;
    final transport = http.runWithClient(
      () => sdk.StreamableHttpClientTransport(
        _url,
        opts: sdk.StreamableHttpClientTransportOptions(
          authProvider: provider,
          oauthUriValidator: (uri, _) {
            if (_trustedHosts.contains(uri.host)) return true;
            untrustedHost ??= uri.host;
            return false;
          },
        ),
      ),
      () => witness,
    );
    try {
      await transport.start();
      try {
        // N'importe quelle requête convient : le serveur répond 401 avant de
        // la lire, ce qui déclenche la découverte et l'enregistrement.
        await transport.send(const sdk.JsonRpcPingRequest(id: 0));
      } catch (error) {
        if (provider.authorizationUrl == null) {
          if (untrustedHost case final host?) throw OAuthHostUntrusted(host);
          // L'erreur ne vient pas de l'authentification.
          if (!witness.challenged) return null;
          if (error is http.ClientException) rethrow;
          if (reused != null && !reused.manual) throw const _StaleClient();
          if (witness.networkError case final lost?) throw lost;
          throw witness.diagnose(reused, '$error');
        }
      }
      final url = provider.authorizationUrl;
      if (url == null) return null;
      final issuer = witness.metadata['issuer'] as String?;
      if (reused != null && !reused.manual && reused.issuer != issuer) {
        throw const _StaleClient();
      }

      final returned = await _authorizer.authorize(url, cancel: _cancel);
      final query = returned.queryParameters;
      final code = query['code'];
      final state = query['state'];
      if (query['error'] == 'access_denied') throw const Cancelled();
      if (code == null || state == null) {
        throw AuthRequired(query['error'] ?? 'Réponse incomplète');
      }
      try {
        await transport.finishAuthRedirect(
          code,
          state: state,
          issuer: query['iss'],
        );
      } on sdk.UnauthorizedError catch (error) {
        throw AuthRequired(error.message);
      }
      return _grant(provider, witness, reused, redirect, issuer);
    } finally {
      await transport.close();
    }
  }

  OAuthGrant _grant(
    _CodeFlow provider,
    _Witness witness,
    OAuthClientInfo? reused,
    Uri redirect,
    String? issuer,
  ) {
    final tokens = provider.received!;
    final lifetime = tokens is sdk.OAuthAuthorizationCodeTokens
        ? tokens.expiresIn
        : null;
    final tokenEndpoint = witness.tokenEndpoint!;
    final revocation = Uri.tryParse(
      '${witness.metadata['revocation_endpoint'] ?? ''}',
    );
    return (
      client: OAuthClientInfo(
        clientId:
            reused?.clientId ?? witness.registration!['client_id']! as String,
        clientSecret:
            reused?.clientSecret ??
            witness.registration?['client_secret'] as String?,
        manual: reused?.manual ?? false,
        redirectUri: redirect,
        issuer: issuer,
        tokenEndpoint: tokenEndpoint,
        // Le SDK n'a pas contrôlé cette adresse : même hôte obligatoire.
        revocationEndpoint: revocation?.host == tokenEndpoint.host
            ? revocation
            : null,
        authMethod: witness.authMethod,
      ),
      access: OAuthAccess(
        token: tokens.accessToken,
        url: _url,
        expiresAt: lifetime == null
            ? null
            : _now().add(Duration(seconds: lifetime)),
      ),
      refreshToken: tokens.refreshToken,
    );
  }
}

/// L'enregistrement conservé n'est plus utilisable : en refaire un.
class _StaleClient implements Exception {
  const _StaleClient();
}

class _CodeFlow implements sdk.OAuthAuthorizationCodeProvider {
  _CodeFlow(this.redirectUri, this._client);

  final OAuthClientInfo? _client;

  @override
  final Uri redirectUri;

  Uri? authorizationUrl;
  sdk.OAuthTokens? received;

  /// Une valeur vide demande au SDK un enregistrement automatique.
  @override
  String get clientId => _client?.clientId ?? '';

  @override
  String? get clientSecret => _client?.clientSecret;

  @override
  List<String> get scopes => const [];

  @override
  Future<sdk.OAuthTokens?> tokens() async => received;

  @override
  Future<void> saveTokens(sdk.OAuthTokens tokens) async => received = tokens;

  @override
  Future<void> redirectToAuthorization() async {}

  @override
  Future<void> redirectToAuthorizationUrl(Uri authorizationUri) async =>
      authorizationUrl = authorizationUri;
}

/// Relève les échanges du parcours, sans rien y changer d'autre que le nom
/// sous lequel l'app se présente.
class _Witness extends http.BaseClient {
  _Witness(this._inner);

  final http.Client _inner;

  /// Le SDK noie une panne de réseau dans son propre message d'erreur.
  Object? networkError;

  bool challenged = false;
  Map<String, Object?> metadata = const {};
  Map<String, Object?>? registration;
  Uri? tokenEndpoint;
  String authMethod = 'none';

  AppFailure diagnose(OAuthClientInfo? client, String detail) {
    if (metadata.isEmpty) return OAuthNotOffered(detail);
    final methods = metadata['code_challenge_methods_supported'];
    if (methods is! List || !methods.contains('S256')) {
      return OAuthUnsafe(detail);
    }
    return OAuthClientNeeded(detail);
  }

  /// Au retour du navigateur, le réseau peut mettre un instant à revenir. Une
  /// demande qui n'a pas pu partir est refaite : la perdre obligerait à tout
  /// recommencer.
  Future<http.StreamedResponse> _send(http.BaseRequest request) async {
    for (final delay in _retryDelays) {
      final again = request is http.Request ? _copy(request) : null;
      try {
        return await _inner.send(request);
      } catch (error) {
        final unsent = switch (networkFailure(error)) {
          NetworkOffline() || HostUnreachable() => true,
          _ => false,
        };
        if (again == null || !unsent) rethrow;
        request = again;
      }
      await Future<void>.delayed(delay);
    }
    return _inner.send(request);
  }

  static const _retryDelays = [
    Duration(milliseconds: 500),
    Duration(seconds: 1),
    Duration(seconds: 2),
  ];

  static http.Request _copy(http.Request from) =>
      http.Request(from.method, from.url)
        ..followRedirects = from.followRedirects
        ..headers.addAll(from.headers)
        ..bodyBytes = from.bodyBytes;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var registering = false;
    if (request is http.Request && request.method == 'POST') {
      final body = request.body;
      if (body.contains('"redirect_uris"')) {
        registering = true;
        request.body = jsonEncode({
          ...jsonDecode(body) as Map<String, Object?>,
          'client_name': 'Hubwren',
        });
      } else if (body.contains('grant_type=authorization_code')) {
        tokenEndpoint = request.url;
        authMethod =
            request.headers.keys.any(
              (name) => name.toLowerCase() == 'authorization',
            )
            ? 'client_secret_basic'
            : body.contains('client_secret=')
            ? 'client_secret_post'
            : 'none';
      }
    }
    final http.StreamedResponse response;
    try {
      response = await _send(request);
    } catch (error) {
      networkError ??= error;
      rethrow;
    }
    if (const {401, 403}.contains(response.statusCode)) challenged = true;
    final describes = request.url.path.contains('/.well-known/');
    if (!(describes || registering) || response.statusCode ~/ 100 != 2) {
      return response;
    }
    final bytes = await response.stream.toBytes();
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
      if (registering) {
        registration = json;
      } else if (json.containsKey('token_endpoint')) {
        metadata = json;
      }
    } catch (_) {
      // Le SDK signalera lui-même une réponse illisible.
    }
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      contentLength: bytes.length,
      request: response.request,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}
