import '../../../core/errors/result.dart';

/// Premiers pas : l'accueil, puis la liste des étapes, puis plus rien.
enum OnboardingStage { welcome, steps, done }

abstract interface class SettingsRepository {
  /// Code de la langue choisie, `null` pour celle du téléphone.
  Future<Result<String?>> readLanguage();

  Future<Result<void>> writeLanguage(String? code);

  /// Durée de conservation du journal d'actions, `null` pour toujours.
  Future<Result<int?>> readLogRetentionDays();

  Future<Result<void>> writeLogRetentionDays(int? days);

  /// [OnboardingStage.welcome] au premier lancement.
  Future<Result<OnboardingStage>> readOnboarding();

  Future<Result<void>> writeOnboarding(OnboardingStage stage);

  /// L'app demande l'empreinte ou le code du téléphone pour s'ouvrir.
  Future<Result<bool>> readAppLock();

  Future<Result<void>> writeAppLock({required bool enabled});
}
