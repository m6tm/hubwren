import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/domain/secret_store.dart';
import '../core/errors/result.dart';
import '../features/ai_providers/domain/ai_provider_config.dart';
import '../features/settings/domain/settings_repository.dart';
import 'di/domain_providers.dart';

/// Ce qui doit être lu avant d'afficher le premier écran.
class StartupData {
  const StartupData({
    required this.languageCode,
    this.onboarding = OnboardingStage.done,
    this.appLock = false,
  });

  final String? languageCode;
  final OnboardingStage onboarding;
  final bool appLock;
}

/// Ouvre la base et lit les préférences. Échoue avec un [AppFailure].
final startupProvider = FutureProvider<StartupData>(
  // C'est l'utilisateur qui relance, depuis l'écran d'erreur.
  retry: (_, _) => null,
  (ref) async {
    final settings = ref.watch(settingsRepositoryProvider);
    await _tidy(ref);
    final onboarding = await settings.readOnboarding();
    final appLock = switch (await settings.readAppLock()) {
      Ok(:final value) => value,
      // Dans le doute, l'app ne s'ouvre pas sans verrou.
      Err(:final failure) => throw failure,
    };
    return switch (await settings.readLanguage()) {
      Ok(:final value) => StartupData(
        languageCode: value,
        appLock: appLock,
        onboarding: switch (onboarding) {
          Ok(:final value) => value,
          Err() => OnboardingStage.done,
        },
      ),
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
  await _forgetLostKeys(ref);
  final days = await ref
      .watch(settingsRepositoryProvider)
      .readLogRetentionDays();
  if (days case Ok(value: final days?)) {
    await log.deleteBefore(DateTime.now().subtract(Duration(days: days)));
  }
}

/// Base restaurée sans le coffre, sur un autre téléphone par exemple : un
/// fournisseur sans clé est oublié, et l'app la redemande. Un coffre qui ne
/// répond pas ne prouve rien.
Future<void> _forgetLostKeys(Ref ref) async {
  final providers = ref.watch(aiProviderRepositoryProvider);
  final secrets = ref.watch(secretStoreProvider);
  for (final type in AiProviderType.values) {
    if (await providers.find(type) case Ok(value: _?)) {
      final key = await secrets.contains(SecretKey.aiKey(type.name));
      if (key case Ok(value: false)) await providers.delete(type);
    }
  }
}
