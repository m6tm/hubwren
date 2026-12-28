import '../../../core/errors/result.dart';

abstract interface class SettingsRepository {
  /// Code de la langue choisie, `null` pour celle du téléphone.
  Future<Result<String?>> readLanguage();

  Future<Result<void>> writeLanguage(String? code);

  /// Durée de conservation du journal d'actions, `null` pour toujours.
  Future<Result<int?>> readLogRetentionDays();

  Future<Result<void>> writeLogRetentionDays(int? days);
}
