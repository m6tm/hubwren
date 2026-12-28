import '../logging/redactor.dart';

/// Tous les échecs prévus de l'app. La hiérarchie est scellée : ajouter un cas
/// oblige à lui écrire un message (voir `failure_text.dart`).
sealed class AppFailure implements Exception {
  const AppFailure([this._detail]);

  final String? _detail;

  /// Pour le diagnostic seulement, jamais montré tel quel. Les secrets y sont
  /// masqués, même si un serveur les a recopiés dans sa réponse.
  String? get detail => switch (_detail) {
    final text? => Redactor.text(text),
    null => null,
  };

  @override
  String toString() =>
      detail == null ? '$runtimeType' : '$runtimeType: $detail';
}

// Réseau

final class NetworkOffline extends AppFailure {
  const NetworkOffline([super.detail]);
}

final class RequestTimeout extends AppFailure {
  const RequestTimeout();
}

final class HostUnreachable extends AppFailure {
  const HostUnreachable([super.detail]);
}

/// Connexion coupée pendant l'échange.
final class ConnectionLost extends AppFailure {
  const ConnectionLost([super.detail]);
}

/// Certificat invalide ou négociation TLS impossible.
final class TlsFailure extends AppFailure {
  const TlsFailure([super.detail]);
}

/// Adresse refusée : HTTP hors du réseau local, identifiants dans l'URL ou
/// hôte non autorisé.
final class UrlRefused extends AppFailure {
  const UrlRefused([super.detail]);
}

final class RedirectRefused extends AppFailure {
  const RedirectRefused();
}

/// Code HTTP sans traitement particulier.
final class HttpFailure extends AppFailure {
  const HttpFailure(this.status, [super.detail]);

  final int status;
}

/// Panne ou surcharge passagère du service.
final class ServiceUnavailable extends AppFailure {
  const ServiceUnavailable([super.detail]);
}

final class RateLimited extends AppFailure {
  const RateLimited({this.retryAfter, String? detail}) : super(detail);

  final Duration? retryAfter;
}

// Authentification

/// Le serveur demande une authentification, absente ou refusée (401).
final class AuthRequired extends AppFailure {
  const AuthRequired([super.detail]);
}

/// Authentifié, mais sans droit suffisant (403).
final class AccessDenied extends AppFailure {
  const AccessDenied([super.detail]);
}

/// L'autorisation passe par [host], que l'utilisateur n'a pas accepté.
final class OAuthHostUntrusted extends AppFailure {
  const OAuthHostUntrusted(this.host);

  final String host;
}

/// Le serveur demande une connexion, mais ne dit pas où se connecter.
final class OAuthNotOffered extends AppFailure {
  const OAuthNotOffered([super.detail]);
}

/// Le service de connexion ne prend pas en charge PKCE, indispensable.
final class OAuthUnsafe extends AppFailure {
  const OAuthUnsafe([super.detail]);
}

/// L'app n'a pas pu s'enregistrer seule : il faut un identifiant client.
final class OAuthClientNeeded extends AppFailure {
  const OAuthClientNeeded([super.detail]);
}

// MCP

final class McpNotConnected extends AppFailure {
  const McpNotConnected();
}

/// Erreur renvoyée par le serveur dans le protocole MCP.
final class McpServerError extends AppFailure {
  const McpServerError(this.code, [super.detail]);

  final int code;
}

/// Réponse incompréhensible ou contraire au protocole.
final class McpProtocolError extends AppFailure {
  const McpProtocolError([super.detail]);
}

/// Aucun transport connu ne fonctionne à cette adresse.
final class McpTransportUnknown extends AppFailure {
  const McpTransportUnknown([super.detail]);
}

// Fournisseurs d'IA

final class AiKeyInvalid extends AppFailure {
  const AiKeyInvalid([super.detail]);
}

/// Crédit épuisé ou plafond de dépenses atteint : attendre un peu ne suffit pas.
final class AiQuotaExceeded extends AppFailure {
  const AiQuotaExceeded([super.detail]);
}

final class AiModelUnknown extends AppFailure {
  const AiModelUnknown([super.detail]);
}

final class AiContextTooLong extends AppFailure {
  const AiContextTooLong([super.detail]);
}

/// Requête refusée : la renvoyer telle quelle échouera encore.
final class AiRequestInvalid extends AppFailure {
  const AiRequestInvalid([super.detail]);
}

// Stockage

/// Le coffre du téléphone ne répond pas.
final class VaultUnavailable extends AppFailure {
  const VaultUnavailable([super.detail]);
}

/// Une valeur existe mais ne se déchiffre plus, par exemple après la
/// restauration du téléphone : il faut la saisir à nouveau.
final class VaultUnreadable extends AppFailure {
  const VaultUnreadable([super.detail]);
}

final class DatabaseFailure extends AppFailure {
  const DatabaseFailure([super.detail]);
}

// Divers

final class Cancelled extends AppFailure {
  const Cancelled();
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure([super.detail]);
}
