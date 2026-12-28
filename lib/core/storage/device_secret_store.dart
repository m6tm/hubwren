import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/secret.dart';
import '../domain/secret_store.dart';
import '../errors/result.dart';

/// Coffre sur Keystore (Android) et Keychain (iOS).
class DeviceSecretStore implements SecretStore {
  const DeviceSecretStore([this._storage = _defaultStorage]);

  static const _defaultStorage = FlutterSecureStorage(
    // Par défaut, le paquet efface tout à la première erreur de déchiffrement.
    // L'app préfère l'expliquer et laisser l'utilisateur décider.
    aOptions: AndroidOptions(resetOnError: false),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final FlutterSecureStorage _storage;

  @override
  Future<Result<Secret?>> read(SecretKey key) async {
    final result = await _guard(() => _storage.read(key: key.name));
    switch (result) {
      case Ok(:final value):
        return Ok(value == null ? null : Secret(value));
      case Err(:final failure):
        // La valeur existe mais ne se lit pas : elle est à ressaisir.
        final exists = await contains(key);
        return Err(
          exists is Ok<bool> && exists.value
              ? VaultUnreadable(failure.detail)
              : failure,
        );
    }
  }

  @override
  Future<Result<void>> write(SecretKey key, Secret value) =>
      _guard(() => _storage.write(key: key.name, value: value.reveal()));

  @override
  Future<Result<void>> delete(SecretKey key) =>
      _guard(() => _storage.delete(key: key.name));

  @override
  Future<Result<void>> deleteServer(String serverId) => _guard(() async {
    for (final name in (await _storage.readAll()).keys.toList()) {
      if ((name as SecretKey).belongsToServer(serverId)) {
        await _storage.delete(key: name);
      }
    }
  });

  @override
  Future<Result<bool>> contains(SecretKey key) =>
      _guard(() => _storage.containsKey(key: key.name));

  @override
  Future<Result<void>> clear() => _guard(_storage.deleteAll);

  /// Le message d'origine est écarté : il pourrait citer une valeur.
  static Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on PlatformException catch (error) {
      return Err(VaultUnavailable(error.code));
    } catch (error) {
      return Err(VaultUnavailable('${error.runtimeType}'));
    }
  }
}
