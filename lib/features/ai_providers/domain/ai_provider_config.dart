import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';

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

  /// Supprime aussi la clé.
  Future<Result<void>> delete(AiProviderType type);
}
