import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/settings_repository.dart';

class DriftSettingsRepository implements SettingsRepository {
  const DriftSettingsRepository(this._db);

  static const _language = 'language';

  static const _logRetention = 'log_retention_days';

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
