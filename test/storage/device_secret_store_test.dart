import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/storage/device_secret_store.dart';

/// Coffre dont les valeurs ne se déchiffrent plus.
class BrokenVault extends TestFlutterSecureStoragePlatform {
  BrokenVault(super.data, {this.dead = false});

  final bool dead;

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) => throw PlatformException(code: 'BadPadding', message: 'sk-valeur');

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) => dead
      ? throw PlatformException(code: 'Keystore')
      : super.containsKey(key: key, options: options);
}

void main() {
  const store = DeviceSecretStore();
  T ok<T>(Result<T> result) => (result as Ok<T>).value;

  test('écrit, lit, teste, supprime', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final key = SecretKey.aiKey('claude');
    expect(ok(await store.read(key)), isNull);
    ok(await store.write(key, const Secret('sk-1')));
    expect(ok(await store.contains(key)), true);
    // Une autre instance relit la même valeur.
    expect(ok(await const DeviceSecretStore().read(key))!.reveal(), 'sk-1');
    ok(await store.delete(key));
    expect(ok(await store.contains(key)), false);
  });

  test('oublier un serveur ne touche pas aux autres', () async {
    FlutterSecureStorage.setMockInitialValues({
      'oauth/s1/access': 'a',
      'oauth/s1/refresh': 'b',
      'header/s1/x-api-key': 'c',
      'oauth/s10/access': 'd',
      'ai_key/claude': 'e',
    });
    ok(await store.deleteServer('s1'));
    final left = await const FlutterSecureStorage().readAll();
    expect(left.keys, unorderedEquals(['oauth/s10/access', 'ai_key/claude']));
    ok(await store.clear());
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
  });

  test('coffre illisible ou muet : échec typé, sans valeur', () async {
    final key = SecretKey.aiKey('claude');
    FlutterSecureStoragePlatform.instance = BrokenVault({key.name: 'x'});
    final unreadable = (await store.read(key) as Err<Secret?>).failure;
    expect(unreadable, isA<VaultUnreadable>());
    expect('$unreadable', isNot(contains('sk-valeur')));
    FlutterSecureStoragePlatform.instance = BrokenVault({}, dead: true);
    expect(
      (await store.read(key) as Err<Secret?>).failure,
      isA<VaultUnavailable>(),
    );
  });
}
