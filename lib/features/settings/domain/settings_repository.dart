import '../../../core/errors/result.dart';

abstract interface class SettingsRepository {
  /// Code de la langue choisie, `null` pour celle du téléphone.
  Future<Result<String?>> readLanguage();

  Future<Result<void>> writeLanguage(String? code);
}
