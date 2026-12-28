import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/settings_repository.dart';

class DriftSettingsRepository implements SettingsRepository {
  const DriftSettingsRepository(this._db);

  static const _language = 'language';

  static const _logRetention = 'log_retention_days';

  static const _onboarding = 'onboarding';

  static const _appLock = 'app_lock';

  final AppDatabase _db;

  @override
  Future<Result<String?>> readLanguage() =>
      guardDatabase(() => _read(_language));

  @override
  Future<Result<void>> writeLanguage(String? code) =>
      guardDatabase(() => _write(_language, code));

  @override
  Future<Result<int?>> readLogRetentionDays() =>
      guardDatabase(() async => int.tryParse(await _read(_logRetention) ?? ''));

  @override
  Future<Result<void>> writeLogRetentionDays(int? days) =>
      guardDatabase(() => _write(_logRetention, days?.toString()));

  @override
  Future<Result<OnboardingStage>> readOnboarding() => guardDatabase(
    () async =>
        OnboardingStage.values.asNameMap()[await _read(_onboarding)] ??
        OnboardingStage.welcome,
  );

  @override
  Future<Result<void>> writeOnboarding(OnboardingStage stage) =>
      guardDatabase(() => _write(_onboarding, stage.name));

  @override
  Future<Result<bool>> readAppLock() =>
      guardDatabase(() async => await _read(_appLock) != null);

  @override
  Future<Result<void>> writeAppLock({required bool enabled}) =>
      guardDatabase(() => _write(_appLock, enabled ? 'on' : null));

  Future<String?> _read(String name) =>
      (_db.select(_db.settings)..where((t) => t.name.equals(name)))
          .map((row) => row.value)
          .getSingleOrNull();

  Future<void> _write(String name, String? value) => value == null
      ? (_db.delete(_db.settings)..where((t) => t.name.equals(name))).go()
      : _db
            .into(_db.settings)
            .insertOnConflictUpdate(
              SettingRow(name: name, value: value).toCompanion(false),
            );
}
