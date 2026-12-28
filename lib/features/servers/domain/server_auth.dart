import '../../../core/errors/result.dart';

/// Connexion d'un compte à un serveur, par OAuth.
abstract interface class ServerAuth {
  /// Ouvre le navigateur et attend le retour. Échoue avec
  /// [OAuthHostUntrusted] si la page de connexion est sur un autre site : à
  /// relancer avec ce site dans [trustedHosts] une fois l'accord donné.
  Future<Result<void>> signIn(
    String serverId,
    Uri url, {
    Set<String> trustedHosts,
    Future<void>? cancel,
  });

  /// Révoque les jetons si possible, puis les efface.
  Future<Result<void>> signOut(String serverId);

  Future<Result<bool>> isSignedIn(String serverId);

  /// Identifiant client fourni par l'utilisateur, `null` s'il n'y en a pas.
  Future<Result<String?>> readClientId(String serverId);

  /// Un [clientId] vide revient à l'enregistrement automatique. Un
  /// [clientSecret] `null` garde celui qui est déjà enregistré.
  Future<Result<void>> saveClientId(
    String serverId,
    String clientId, {
    String? clientSecret,
  });

  /// À déclarer auprès du service quand on y crée un identifiant client.
  Uri get redirectUri;
}

/// Ouvre la page d'autorisation et rend l'adresse de retour complète.
abstract interface class Authorizer {
  /// Adresse de retour habituelle.
  Uri get defaultRedirect;

  /// Adresse de retour de la prochaine autorisation, si possible [preferred].
  Future<Uri> prepareRedirect({Uri? preferred});

  /// Lève un [AppFailure] si l'utilisateur renonce.
  Future<Uri> authorize(Uri authorizationUrl, {Future<void>? cancel});
}
