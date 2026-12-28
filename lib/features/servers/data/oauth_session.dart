import 'package:http/http.dart' as http;
import 'package:mcp_dart/mcp_dart.dart' as sdk;

import '../domain/mcp_client.dart';

/// Autorisation OAuth d'un serveur, gardée en mémoire seulement.
///
/// Le SDK s'occupe de la découverte, de l'enregistrement, de PKCE, de `state`
/// et de l'échange du code. Restent à la charge de l'app : ouvrir le
/// navigateur, recevoir le retour, garder et rafraîchir les jetons.
///
/// L'autorisation passe par un transport à part. `McpClient.connect` ferme en
/// effet le sien dès l'erreur 401, et perd avec lui `state` et le secret PKCE,
/// avant que l'utilisateur ait pu répondre.
class OAuthSession implements sdk.OAuthClientProvider {
  OAuthSession(this.serverUrl, this._authorizer);

  final Uri serverUrl;
  final McpAuthorizer _authorizer;
  sdk.OAuthTokens? _tokens;

  bool get hasTokens => _tokens != null;

  @override
  Future<sdk.OAuthTokens?> tokens() async => _tokens;

  /// Appelé par le SDK sur une erreur 401. Rien à faire ici : la connexion
  /// échoue, puis l'app décide d'appeler [authorize].
  @override
  Future<void> redirectToAuthorization() async {}

  /// Parcours complet. Lève [UntrustedOAuthHost] ou `UnauthorizedError`.
  Future<void> authorize({
    required http.Client Function() httpClient,
    required Set<String> trustedHosts,
  }) async {
    _tokens = null;
    final provider = _CodeFlow(await _authorizer.prepareRedirect());
    String? untrustedHost;
    final transport = http.runWithClient(
      () => sdk.StreamableHttpClientTransport(
        serverUrl,
        opts: sdk.StreamableHttpClientTransportOptions(
          authProvider: provider,
          oauthUriValidator: (uri, _) {
            if (trustedHosts.contains(uri.host)) return true;
            untrustedHost ??= uri.host;
            return false;
          },
        ),
      ),
      httpClient,
    );
    try {
      await transport.start();
      try {
        // N'importe quelle requête convient : le serveur répond 401 avant de
        // la lire, ce qui déclenche la découverte et l'enregistrement.
        await transport.send(const sdk.JsonRpcPingRequest(id: 0));
      } on sdk.UnauthorizedError {
        if (untrustedHost case final host?) throw UntrustedOAuthHost(host);
        if (provider.authorizationUrl == null) rethrow;
      }
      final url = provider.authorizationUrl;
      if (url == null) return; // Le serveur n'exige finalement rien.

      final query = (await _authorizer.authorize(url)).queryParameters;
      final code = query['code'];
      final state = query['state'];
      if (code == null || state == null) {
        throw sdk.UnauthorizedError(query['error'] ?? 'Réponse incomplète');
      }
      await transport.finishAuthRedirect(
        code,
        state: state,
        issuer: query['iss'],
      );
      _tokens = provider.received;
    } finally {
      await transport.close();
    }
  }
}

/// L'autorisation passe par un hôte que l'utilisateur n'a pas accepté.
class UntrustedOAuthHost implements Exception {
  const UntrustedOAuthHost(this.host);

  final String host;
}

class _CodeFlow implements sdk.OAuthAuthorizationCodeProvider {
  _CodeFlow(this.redirectUri);

  @override
  final Uri redirectUri;

  Uri? authorizationUrl;
  sdk.OAuthTokens? received;

  /// Une valeur vide demande au SDK un enregistrement dynamique.
  @override
  String get clientId => '';

  @override
  String? get clientSecret => null;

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
