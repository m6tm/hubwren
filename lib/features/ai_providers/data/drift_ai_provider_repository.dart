import '../../../core/domain/secret_store.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/guard.dart';
import '../domain/ai_provider_config.dart';
import '../domain/llm_model.dart';
import 'model_catalog_json.dart';

class DriftAiProviderRepository implements AiProviderRepository {
  const DriftAiProviderRepository(this._db, this._secrets);

  final AppDatabase _db;
  final SecretStore _secrets;

  @override
  Stream<List<AiProviderConfig>> watchAll() =>
      _db.select(_db.aiProviders).map(_fromRow).watch().guarded();

  static AiProviderConfig _fromRow(AiProviderRow row) => AiProviderConfig(
    type: row.type,
    defaultModel: row.defaultModel,
    lastTestedAt: row.lastTestedAt,
  );

  @override
  Future<Result<AiProviderConfig?>> find(AiProviderType type) => guardDatabase(
    () => (_db.select(
      _db.aiProviders,
    )..where((t) => t.type.equalsValue(type))).map(_fromRow).getSingleOrNull(),
  );

  @override
  Future<Result<ModelCatalog?>> readCatalog(AiProviderType type) =>
      guardDatabase(
        () =>
            (_db.select(_db.modelCatalogs)
                  ..where((t) => t.type.equalsValue(type)))
                .map(
                  (row) => ModelCatalog(
                    decodeModels(row.content['models']! as List<Object?>),
                    row.fetchedAt,
                  ),
                )
                .getSingleOrNull(),
      );

  @override
  Future<Result<void>> saveCatalog(
    AiProviderType type,
    ModelCatalog? catalog,
  ) => guardDatabase(
    () => catalog == null
        ? (_db.delete(
            _db.modelCatalogs,
          )..where((t) => t.type.equalsValue(type))).go()
        : _db
              .into(_db.modelCatalogs)
              .insertOnConflictUpdate(
                ModelCatalogRow(
                  type: type,
                  content: {'models': encodeModels(catalog.models)},
                  fetchedAt: catalog.fetchedAt!,
                ).toCompanion(false),
              ),
  );

  @override
  Future<Result<void>> save(AiProviderConfig config) => guardDatabase(
    () => _db
        .into(_db.aiProviders)
        .insertOnConflictUpdate(
          AiProviderRow(
            type: config.type,
            defaultModel: config.defaultModel,
            lastTestedAt: config.lastTestedAt,
          ).toCompanion(false),
        ),
  );

  @override
  Future<Result<void>> delete(AiProviderType type) async {
    final secret = await _secrets.delete(SecretKey.aiKey(type.name));
    if (secret case Err(:final failure)) return Err(failure);
    return guardDatabase(
      () => (_db.delete(
        _db.aiProviders,
      )..where((t) => t.type.equalsValue(type))).go(),
    );
  }
}
