import 'dart:convert';

import '../../../../core/domain/secret.dart';
import '../../../../core/domain/secret_store.dart';
import '../../../../core/errors/result.dart';

/// Identité de l'app auprès d'un service de connexion.
class OAuthClientInfo {
  const OAuthClientInfo({
    required this.clientId,
    this.clientSecret,
    this.manual = false,
    this.redirectUri,
    this.issuer,
    this.tokenEndpoint,
    this.revocationEndpoint,
    this.authMethod = 'none',
  });

  factory OAuthClientInfo.fromJson(Map<String, Object?> json) {
    Uri? uri(String key) => switch (json[key]) {
      final String value => Uri.parse(value),
      _ => null,
    };
    return OAuthClientInfo(
      clientId: json['clientId']! as String,
      clientSecret: json['clientSecret'] as String?,
      manual: json['manual'] == true,
      redirectUri: uri('redirectUri'),
      issuer: json['issuer'] as String?,
      tokenEndpoint: uri('tokenEndpoint'),
      revocationEndpoint: uri('revocationEndpoint'),
      authMethod: json['authMethod'] as String? ?? 'none',
    );
  }

  final String clientId;
  final String? clientSecret;

  /// Fourni par l'utilisateur, et non obtenu par enregistrement automatique.
  final bool manual;
  final Uri? redirectUri;
  final String? issuer;
  final Uri? tokenEndpoint;
  final Uri? revocationEndpoint;

  /// Façon de s'identifier au point d'accès des jetons.
  final String authMethod;

  Map<String, Object?> toJson() => {
    'clientId': clientId,
    'clientSecret': ?clientSecret,
    'manual': manual,
    'redirectUri': ?redirectUri?.toString(),
    'issuer': ?issuer,
    'tokenEndpoint': ?tokenEndpoint?.toString(),
    'revocationEndpoint': ?revocationEndpoint?.toString(),
    'authMethod': authMethod,
  };
}

class OAuthAccess {
  const OAuthAccess({required this.token, required this.url, this.expiresAt});

  factory OAuthAccess.fromJson(Map<String, Object?> json) => OAuthAccess(
    token: json['token']! as String,
    url: Uri.parse(json['url']! as String),
    expiresAt: switch (json['expiresAt']) {
      final String value => DateTime.parse(value),
      _ => null,
    },
  );

  final String token;

  /// Le jeton n'est envoyé qu'à cette adresse de serveur, même si celle de la
  /// fiche change.
  final Uri url;
  final DateTime? expiresAt;

  Map<String, Object?> toJson() => {
    'token': token,
    'url': '$url',
    'expiresAt': ?expiresAt?.toUtc().toIso8601String(),
  };
}

/// Lecture et écriture dans le coffre. Lève un [AppFailure].
class OAuthVault {
  const OAuthVault(this._secrets);

  final SecretStore _secrets;

  Future<OAuthClientInfo?> readClient(String id) =>
      _readJson(SecretKey.oauthClient(id), OAuthClientInfo.fromJson);

  Future<OAuthAccess?> readAccess(String id) =>
      _readJson(SecretKey.oauthAccess(id), OAuthAccess.fromJson);

  Future<String?> readRefresh(String id) async =>
      _get(await _secrets.read(SecretKey.oauthRefresh(id)))?.reveal();

  Future<void> writeClient(String id, OAuthClientInfo client) =>
      _write(SecretKey.oauthClient(id), jsonEncode(client.toJson()));

  /// Le jeton de renouvellement d'abord : souvent à usage unique, c'est celui
  /// qu'il ne faut pas perdre.
  Future<void> writeTokens(
    String id,
    OAuthAccess access,
    String? refresh,
  ) async {
    if (refresh != null) await _write(SecretKey.oauthRefresh(id), refresh);
    await _write(SecretKey.oauthAccess(id), jsonEncode(access.toJson()));
  }

  Future<void> deleteTokens(String id) async {
    _get(await _secrets.delete(SecretKey.oauthRefresh(id)));
    _get(await _secrets.delete(SecretKey.oauthAccess(id)));
  }

  Future<void> deleteClient(String id) async =>
      _get(await _secrets.delete(SecretKey.oauthClient(id)));

  Future<T?> _readJson<T>(
    SecretKey key,
    T Function(Map<String, Object?>) parse,
  ) async {
    final secret = _get(await _secrets.read(key));
    if (secret == null) return null;
    try {
      return parse(jsonDecode(secret.reveal()) as Map<String, Object?>);
    } catch (_) {
      throw const VaultUnreadable();
    }
  }

  Future<void> _write(SecretKey key, String value) async =>
      _get(await _secrets.write(key, Secret(value)));

  static T _get<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}
