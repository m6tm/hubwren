import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/storage/app_database.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'journeys.dart';

/// Les parcours sur l'ordinateur : vraies connexions, vraie base sur disque ;
/// seul le coffre est simulé. `integration_test/` les rejoue sur un téléphone.
void main() {
  // Temps et réseau réels, contrairement aux autres tests d'écran.
  _RealNetworkBinding();
  final folder = Directory.systemTemp.createTempSync('hubwren-parcours');
  tearDownAll(() => folder.deleteSync(recursive: true));

  journeys(
    JourneyDevice(
      openDatabase: () =>
          AppDatabase(NativeDatabase(File('${folder.path}/hubwren.sqlite'))),
      files: () async => [folder],
      secrets: FakeSecretStore(),
      screen: const Size(411, 890),
    ),
  );
}

class _RealNetworkBinding extends LiveTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}
