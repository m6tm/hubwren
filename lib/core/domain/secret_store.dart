import '../errors/result.dart';
import 'secret.dart';

/// Coffre du téléphone. Seul endroit où un secret est conservé.
abstract interface class SecretStore {
  /// `null` si rien n'est enregistré sous [key].
  Future<Result<Secret?>> read(SecretKey key);

  Future<Result<void>> write(SecretKey key, Secret value);

  Future<Result<void>> delete(SecretKey key);

  /// Oublie tous les secrets d'un serveur.
  Future<Result<void>> deleteServer(String serverId);

  /// Vérifie la présence sans lire la valeur.
  Future<Result<bool>> contains(SecretKey key);

  /// Vide le coffre : seule issue quand il ne se déchiffre plus.
  Future<Result<void>> clear();
}

/// Noms des entrées du coffre, documentés dans `docs/ARCHITECTURE.md`.
extension type const SecretKey._(String name) {
  SecretKey.aiKey(String provider) : this._('ai_key/${_part(provider)}');

  SecretKey.oauthAccess(String serverId)
    : this._('oauth/${_part(serverId)}/access');

  SecretKey.oauthRefresh(String serverId)
    : this._('oauth/${_part(serverId)}/refresh');

  SecretKey.oauthClient(String serverId)
    : this._('oauth/${_part(serverId)}/client');

  /// Le nom d'un en-tête ne dépend pas de la casse.
  SecretKey.header(String serverId, String header)
    : this._('header/${_part(serverId)}/${_part(header.toLowerCase())}');

  bool belongsToServer(String serverId) =>
      name.startsWith('oauth/${_part(serverId)}/') ||
      name.startsWith('header/${_part(serverId)}/');

  /// Aucun `/` dans une partie : un nom ne peut pas en imiter un autre.
  static String _part(String value) => Uri.encodeComponent(value);
}
