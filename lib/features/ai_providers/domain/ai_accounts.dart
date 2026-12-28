import '../../../core/domain/secret.dart';
import '../../../core/domain/secret_store.dart';
import '../../../core/errors/result.dart';
import 'ai_provider_config.dart';
import 'llm_model.dart';
import 'llm_provider.dart';

/// Ce qui surprend dans une clé saisie. Une aide, sauf [unusable].
enum KeyWarning {
  /// Caractères qu'une requête ne peut pas transporter.
  unusable,
  tooShort,
  unusualStart,
}

/// Clés, modèles par défaut et listes de modèles des fournisseurs d'IA.
class AiAccounts {
  AiAccounts({
    required this._repository,
    required this._secrets,
    required this._provider,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Au-delà, la liste des modèles est relue.
  static const catalogLifetime = Duration(hours: 24);

  final AiProviderRepository _repository;
  final SecretStore _secrets;
  final LlmProvider Function(AiProviderType type) _provider;
  final DateTime Function() _now;

  /// Un collage ajoute souvent des espaces ou des guillemets.
  static String cleanKey(String raw) =>
      raw.replaceAll(RegExp('[\\s"\'\u200b\ufeff]'), '');

  static KeyWarning? checkKey(AiProviderType type, String raw) {
    final key = cleanKey(raw);
    if (!RegExp(r'^[\x21-\x7e]+$').hasMatch(key)) return KeyWarning.unusable;
    if (key.length < 20) return KeyWarning.tooShort;
    final start = switch (type) {
      AiProviderType.claude => 'sk-ant-',
      AiProviderType.openai => 'sk-',
      // Google délivre plusieurs formes de clés.
      AiProviderType.gemini => '',
    };
    final confused = type != AiProviderType.claude && key.startsWith('sk-ant-');
    return key.startsWith(start) && !confused ? null : KeyWarning.unusualStart;
  }

  /// Une clé qui en remplace une autre garde le modèle par défaut choisi.
  Future<Result<void>> saveKey(AiProviderType type, String raw) async {
    final existing = await _config(type);
    if (existing case Err(:final failure)) return Err(failure);
    final config = (existing as Ok<AiProviderConfig?>).value;
    final key = SecretKey.aiKey(type.name);
    final stored = await _secrets.write(key, Secret(cleanKey(raw)));
    if (stored is Err) return stored;
    // Sans la date du dernier test : il portait sur l'ancienne clé.
    final saved = await _repository.save(
      AiProviderConfig(
        type: type,
        defaultModel: config?.defaultModel ?? builtInModels[type]!.first.id,
      ),
    );
    // Sans fiche, la clé serait dans le coffre sans que l'app la montre.
    if (saved is Err && config == null) await _secrets.delete(key);
    if (saved is Ok) await _repository.saveCatalog(type, null);
    return saved;
  }

  Future<Result<void>> deleteKey(AiProviderType type) =>
      _repository.delete(type);

  /// Derniers caractères de la clé, pour la reconnaître.
  Future<Result<String?>> keyHint(AiProviderType type) async =>
      switch (await _secrets.read(SecretKey.aiKey(type.name))) {
        Ok(value: final secret?) => Ok(switch (secret.reveal()) {
          final key when key.length >= 12 => key.substring(key.length - 4),
          _ => '',
        }),
        Ok() => const Ok(null),
        Err(:final failure) => Err(failure),
      };

  /// Demande la liste des modèles, ce qui ne coûte rien et vérifie la clé.
  Future<Result<void>> testKey(
    AiProviderType type, {
    Future<void>? cancel,
  }) async {
    final fetched = await _fetch(type, cancel: cancel);
    if (fetched case Err(:final failure)) return Err(failure);
    return _update(type, (c) => c.copyWith(lastTestedAt: _now().toUtc()));
  }

  Future<Result<void>> setDefaultModel(AiProviderType type, String model) =>
      _update(type, (config) => config.copyWith(defaultModel: model));

  /// Liste du fournisseur, sinon la dernière connue, sinon celle de secours.
  Future<ModelCatalog> models(
    AiProviderType type, {
    bool refresh = false,
  }) async {
    final cached = switch (await _repository.readCatalog(type)) {
      Ok(:final value) => value,
      Err() => null,
    };
    final fresh =
        cached?.fetchedAt != null &&
        _now().difference(cached!.fetchedAt!) < catalogLifetime;
    if (fresh && !refresh) return cached;
    if (await _config(type) case Ok(value: _?)) {
      if (await _fetch(type) case Ok(:final value)) return value;
    }
    return cached ?? ModelCatalog.builtIn(type);
  }

  Future<Result<ModelCatalog>> _fetch(
    AiProviderType type, {
    Future<void>? cancel,
  }) async {
    final result = await _provider(type).listModels(cancel: cancel);
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final models):
        final catalog = models.isEmpty
            ? ModelCatalog(builtInModels[type]!, _now().toUtc())
            : ModelCatalog(models, _now().toUtc());
        // Une liste non enregistrée sera simplement relue.
        await _repository.saveCatalog(type, catalog);
        return Ok(catalog);
    }
  }

  Future<Result<void>> _update(
    AiProviderType type,
    AiProviderConfig Function(AiProviderConfig config) change,
  ) async => switch (await _config(type)) {
    // La clé a pu être supprimée entre-temps : ne pas recréer la fiche.
    Ok(value: null) => const Ok(null),
    Ok(value: final config?) => await _repository.save(change(config)),
    Err(:final failure) => Err(failure),
  };

  Future<Result<AiProviderConfig?>> _config(AiProviderType type) =>
      _repository.find(type);
}

/// Modèle à utiliser pour une conversation.
sealed class ModelChoice {
  const ModelChoice();

  /// [provider] et [model] viennent de la conversation, `null` pour les valeurs
  /// par défaut. [catalogOf] rend la dernière liste connue.
  factory ModelChoice.resolve({
    required List<AiProviderConfig> configs,
    required ModelCatalog? Function(AiProviderType type) catalogOf,
    AiProviderType? provider,
    String? model,
  }) {
    final byType = {for (final config in configs) config.type: config};
    final type =
        provider ?? AiProviderType.values.where(byType.containsKey).firstOrNull;
    if (type == null) return const NoProvider();
    final config = byType[type];
    if (config == null) return KeyMissing(type);
    final id = model ?? config.defaultModel;
    final catalog = catalogOf(type);
    // La liste de secours est incomplète : elle ne prouve pas une disparition.
    if (catalog != null && !catalog.isBuiltIn && catalog.find(id) == null) {
      return ModelGone(type, id);
    }
    return ModelReady(type, id);
  }
}

final class ModelReady extends ModelChoice {
  const ModelReady(this.provider, this.model);

  final AiProviderType provider;
  final String model;
}

/// Aucune clé enregistrée.
final class NoProvider extends ModelChoice {
  const NoProvider();
}

/// La clé du fournisseur de cette conversation a été supprimée.
final class KeyMissing extends ModelChoice {
  const KeyMissing(this.provider);

  final AiProviderType provider;
}

final class ModelGone extends ModelChoice {
  const ModelGone(this.provider, this.model);

  final AiProviderType provider;
  final String model;
}
