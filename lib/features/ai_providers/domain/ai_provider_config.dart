import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';
import 'llm_model.dart';

enum AiProviderType { claude, openai, gemini }

/// Réglages d'un fournisseur. Sa clé est dans le coffre.
final class AiProviderConfig extends ValueObject {
  const AiProviderConfig({
    required this.type,
    required this.defaultModel,
    this.lastTestedAt,
  });

  final AiProviderType type;
  final String defaultModel;

  /// Date du dernier test réussi.
  final DateTime? lastTestedAt;

  AiProviderConfig copyWith({String? defaultModel, DateTime? lastTestedAt}) =>
      AiProviderConfig(
        type: type,
        defaultModel: defaultModel ?? this.defaultModel,
        lastTestedAt: lastTestedAt ?? this.lastTestedAt,
      );

  @override
  List<Object?> get props => [type, defaultModel, lastTestedAt];
}

abstract interface class AiProviderRepository {
  Stream<List<AiProviderConfig>> watchAll();

  Future<Result<void>> save(AiProviderConfig config);

  Future<Result<AiProviderConfig?>> find(AiProviderType type);

  /// Dernière liste de modèles lue chez le fournisseur.
  Future<Result<ModelCatalog?>> readCatalog(AiProviderType type);

  /// `null` pour l'oublier.
  Future<Result<void>> saveCatalog(AiProviderType type, ModelCatalog? catalog);

  /// Supprime aussi la clé et la liste des modèles.
  Future<Result<void>> delete(AiProviderType type);
}
