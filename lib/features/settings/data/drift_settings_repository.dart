import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/settings_repository.dart';

class DriftSettingsRepository implements SettingsRepository {
  const DriftSettingsRepository(this._db);

  static const _language = 'language';

  final AppDatabase _db;

  @override
  Future<Result<String?>> readLanguage() => guardDatabase(
    () => (_db.select(_db.settings)..where((t) => t.name.equals(_language)))
        .map((row) => row.value)
        .getSingleOrNull(),
  );

  @override
  Future<Result<void>> writeLanguage(String? code) => guardDatabase(
    () => code == null
        ? (_db.delete(
            _db.settings,
          )..where((t) => t.name.equals(_language))).go()
        : _db
              .into(_db.settings)
              .insertOnConflictUpdate(
                SettingRow(name: _language, value: code).toCompanion(false),
              ),
  );
}
