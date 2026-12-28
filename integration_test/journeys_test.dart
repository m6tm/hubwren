import 'dart:io';

import 'package:hubwren/core/storage/app_database.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/journeys/journeys.dart';

/// Les parcours sur un téléphone ou un émulateur, avec le vrai coffre et la
/// vraie base. Désinstaller l'app avant : ils partent d'un premier lancement.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  journeys(
    JourneyDevice(
      openDatabase: AppDatabase.onDevice,
      files: () async => [
        await getApplicationSupportDirectory(),
        await getApplicationDocumentsDirectory(),
        await getTemporaryDirectory(),
        // Android : préférences partagées, où finit aussi le coffre chiffré.
        Directory(
          '${(await getApplicationSupportDirectory()).parent.path}/shared_prefs',
        ),
      ],
    ),
  );
}
