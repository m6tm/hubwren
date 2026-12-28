import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/domain/secret_store.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/network/network_exception.dart';
import '../../domain/server_auth.dart';
import 'oauth_credentials.dart';
import 'oauth_flow.dart';

/// Connexion OAuth des serveurs : parcours, garde des jetons au coffre,
/// renouvellement et déconnexion.
class McpOAuth implements ServerAuth {
  McpOAuth({
    required SecretStore secrets,
    required this._authorizer,
    required this._httpClient,
    this._now = DateTime.now,
  }) : _vault = OAuthVault(secrets);

  /// Marge avant l'expiration, pour qu'un jeton ne meure pas en route.
  static const _margin = Duration(seconds: 60);

  final OAuthVault _vault;
  final Authorizer _authorizer;
  final http.Client Function() _httpClient;
  final DateTime Function() _now;

  /// Un seul renouvellement à la fois par serveur : un jeton de renouvellement
  /// ne sert souvent qu'une fois.
  final Map<String, Future<String?>> _renewals = {};

  @override
  Uri get redirectUri => _authorizer.defaultRedirect;

  @override
  Future<Result<void>> signIn(
    String serverId,
    Uri url, {
    Set<String> trustedHosts = const {},
    Future<void>? cancel,
  }) => _guard(() async {
    final known = await _vault.readClient(serverId);
    try {
      final grant = await OAuthFlow(
        url: url,
        authorizer: _authorizer,
        httpClient: _httpClient,
        trustedHosts: trustedHosts,
        now: _now,
        cancel: cancel,
      ).run(known);
      if (grant == null) return;
      await _vault.deleteTokens(serverId);
      await _vault.writeClient(serverId, grant.client);
      await _vault.writeTokens(serverId, grant.access, grant.refreshToken);
    } on OAuthHostUntrusted {
      rethrow;
    } catch (_) {
      // Si le service a oublié l'app, il l'affiche dans le navigateur sans
      // nous prévenir. Le prochain essai repart d'un enregistrement neuf.
      if (known != null && !known.manual) await _vault.deleteClient(serverId);
      rethrow;
    }
  });

  @override
  Future<Result<void>> signOut(String serverId) => _guard(() async {
    final client = await _vault.readClient(serverId);
    final refresh = await _vault.readRefresh(serverId);
    final access = await _vault.readAccess(serverId);
    await _vault.deleteTokens(serverId);
    if (client != null && !client.manual) await _vault.deleteClient(serverId);
    final endpoint = client?.revocationEndpoint;
    final token = refresh ?? access?.token;
    if (endpoint == null || token == null) return;
    try {
      await _post(endpoint, client!, {
        'token': token,
        'token_type_hint': refresh == null ? 'access_token' : 'refresh_token',
      }).timeout(const Duration(seconds: 10));
    } catch (_) {
      // Sans réseau, le jeton expirera de lui-même : le téléphone l'a oublié.
    }
  });

  @override
  Future<Result<bool>> isSignedIn(String serverId) =>
      _guard(() async => await _vault.readAccess(serverId) != null);

  @override
  Future<Result<String?>> readClientId(String serverId) => _guard(() async {
    final client = await _vault.readClient(serverId);
    return client != null && client.manual ? client.clientId : null;
  });

  @override
  Future<Result<void>> saveClientId(
    String serverId,
    String clientId, {
    String? clientSecret,
  }) => _guard(() async {
    final known = await _vault.readClient(serverId);
    if (clientId.isEmpty) {
      if (known != null && known.manual) {
        await _vault.deleteTokens(serverId);
        await _vault.deleteClient(serverId);
      }
      return;
    }
    final same = known != null && known.manual && known.clientId == clientId;
    if (same && clientSecret == null) return;
    await _vault.deleteTokens(serverId);
    await _vault.writeClient(
      serverId,
      OAuthClientInfo(
        clientId: clientId,
        clientSecret: clientSecret,
        manual: true,
      ),
    );
  });

  /// Jeton à joindre à une requête vers [url], renouvelé s'il va expirer.
  /// `null` : pas connecté. Lève un [AppFailure].
  Future<String?> accessToken(String serverId, Uri url) async {
    final access = await _vault.readAccess(serverId);
    if (access == null || access.url != url) return null;
    final expiresAt = access.expiresAt;
    if (expiresAt == null || _now().add(_margin).isBefore(expiresAt)) {
      return access.token;
    }
    // Sans jeton de renouvellement, on tente celui-ci : le serveur tranchera.
    return await renew(serverId, access.token) ?? access.token;
  }

  /// Remplace [rejected]. `null` : l'utilisateur doit se reconnecter.
  Future<String?> renew(String serverId, String rejected) =>
      _renewals[serverId] ??= _renew(serverId, rejected).whenComplete(() {
        // Sans accolades, la fonction rendrait ce futur, qui s'attendrait
        // lui-même.
        _renewals.remove(serverId);
      });

  Future<String?> _renew(String serverId, String rejected) async {
    final access = await _vault.readAccess(serverId);
    if (access == null) return null;
    // Une autre requête l'a déjà renouvelé.
    if (access.token != rejected) return access.token;
    final refresh = await _vault.readRefresh(serverId);
    final client = await _vault.readClient(serverId);
    final endpoint = client?.tokenEndpoint;
    if (refresh == null || endpoint == null) return null;

    final response = await _post(endpoint, client!, {
      'grant_type': 'refresh_token',
      'refresh_token': refresh,
      'resource': '${access.url}',
    });
    // Déconnecté pendant l'échange : ne rien réécrire.
    if (await _vault.readRefresh(serverId) != refresh) return null;
    if (const {400, 401, 403}.contains(response.statusCode)) {
      // Révoqué ou expiré : définitif.
      await _vault.deleteTokens(serverId);
      return null;
    }
    if (response.statusCode != 200) {
      throw ServiceUnavailable('Renouvellement : ${response.statusCode}');
    }
    final Map<String, Object?> json;
    try {
      json = jsonDecode(response.body) as Map<String, Object?>;
    } catch (_) {
      throw const ServiceUnavailable('Renouvellement illisible');
    }
    final token = json['access_token'];
    if (token is! String || token.isEmpty) {
      throw const ServiceUnavailable('Renouvellement sans jeton');
    }
    final lifetime = json['expires_in'];
    await _vault.writeTokens(
      serverId,
      OAuthAccess(
        token: token,
        url: access.url,
        expiresAt: lifetime is num
            ? _now().add(Duration(seconds: lifetime.toInt()))
            : null,
      ),
      json['refresh_token'] as String?,
    );
    return token;
  }

  Future<http.Response> _post(
    Uri endpoint,
    OAuthClientInfo client,
    Map<String, String> form,
  ) async {
    final http.Client httpClient = _httpClient();
    final secret = client.clientSecret;
    final basic = client.authMethod == 'client_secret_basic' && secret != null;
    try {
      return await httpClient.post(
        endpoint,
        headers: {
          'accept': 'application/json',
          if (basic)
            'authorization':
                'Basic ${base64.encode(utf8.encode('${Uri.encodeQueryComponent(client.clientId)}:${Uri.encodeQueryComponent(secret)}'))}',
        },
        body: {
          ...form,
          if (!basic) 'client_id': client.clientId,
          if (client.authMethod == 'client_secret_post')
            'client_secret': ?secret,
        },
      );
    } finally {
      httpClient.close();
    }
  }

  static Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on AppFailure catch (failure) {
      return Err(failure);
    } catch (error) {
      return Err(
        networkFailure(error) ?? OAuthNotOffered('${error.runtimeType}'),
      );
    }
  }
}

/// Joint le jeton d'un serveur à ses requêtes, et le renouvelle une fois s'il
/// est refusé.
class OAuthHttpClient extends http.BaseClient {
  OAuthHttpClient({
    required this._inner,
    required this._auth,
    required this._serverId,
    required this._serverUrl,
  });

  final http.Client _inner;
  final McpOAuth _auth;
  final String _serverId;
  final Uri _serverUrl;

  static const _header = 'authorization';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // Un en-tête choisi par l'utilisateur l'emporte. Le jeton ne va jamais à
    // un autre site que celui du serveur.
    final theirs = request.headers.keys.any((k) => k.toLowerCase() == _header);
    if (theirs || request.url.origin != _serverUrl.origin) {
      return _inner.send(request);
    }
    final token = await _ask(
      () => _auth.accessToken(_serverId, _serverUrl),
      request.url,
    );
    if (token == null) return _inner.send(request);

    final replay = request is http.Request ? _copy(request) : null;
    request.headers[_header] = 'Bearer $token';
    final response = await _inner.send(request);
    if (response.statusCode != 401 || replay == null) return response;
    final renewed = await _ask(
      () => _auth.renew(_serverId, token),
      request.url,
    );
    if (renewed == null) return response;
    // Un 401 signifie que la demande n'a pas été traitée : la rejouer est sûr.
    unawaited(response.stream.listen(null).cancel());
    return _inner.send(replay..headers[_header] = 'Bearer $renewed');
  }

  static Future<String?> _ask(
    Future<String?> Function() action,
    Uri url,
  ) async {
    try {
      return await action();
    } on AppFailure catch (failure) {
      throw NetworkException(failure, url);
    }
  }

  static http.Request _copy(http.Request from) =>
      http.AbortableRequest(
          from.method,
          from.url,
          abortTrigger: from is http.Abortable
              ? (from as http.Abortable).abortTrigger
              : null,
        )
        ..followRedirects = from.followRedirects
        ..headers.addAll(from.headers)
        ..bodyBytes = from.bodyBytes;

  @override
  void close() => _inner.close();
}
