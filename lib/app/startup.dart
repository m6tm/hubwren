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
    await _tidy(ref);
    return switch (await settings.readLanguage()) {
      Ok(:final value) => StartupData(languageCode: value),
      Err(:final failure) => throw failure,
    };
  },
);

/// Remet en ordre ce que l'arrêt précédent a pu couper, avant tout affichage :
/// aucun outil n'est relancé (REL-3). Puis purge le journal si demandé.
Future<void> _tidy(Ref ref) async {
  final log = ref.watch(actionLogRepositoryProvider);
  for (final result in [
    await ref.watch(messageRepositoryProvider).recover(),
    await log.recover(),
  ]) {
    if (result case Err(:final failure)) throw failure;
  }
  final days = await ref
      .watch(settingsRepositoryProvider)
      .readLogRetentionDays();
  if (days case Ok(value: final days?)) {
    await log.deleteBefore(DateTime.now().subtract(Duration(days: days)));
  }
}
