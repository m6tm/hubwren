import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/result.dart';
import 'di/domain_providers.dart';

/// Ce qui doit être lu avant d'afficher le premier écran.
class StartupData {
  const StartupData({required this.languageCode});

  final String? languageCode;
}

/// Ouvre la base et lit les préférences. Échoue avec un [AppFailure].
final startupProvider = FutureProvider<StartupData>(
  // C'est l'utilisateur qui relance, depuis l'écran d'erreur.
  retry: (_, _) => null,
  (ref) async {
    final settings = ref.watch(settingsRepositoryProvider);
    return switch (await settings.readLanguage()) {
      Ok(:final value) => StartupData(languageCode: value),
      Err(:final failure) => throw failure,
    };
  },
);
