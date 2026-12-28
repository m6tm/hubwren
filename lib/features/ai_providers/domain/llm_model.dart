import '../../../core/domain/value_object.dart';
import 'ai_provider_config.dart';

final class LlmModel extends ValueObject {
  const LlmModel({
    required this.id,
    String? name,
    this.contextWindow,
    this.maxOutputTokens,
    this.supportsTools,
  }) : name = name ?? id;

  final String id;
  final String name;

  /// En jetons, `null` si le fournisseur ne le dit pas.
  final int? contextWindow;
  final int? maxOutputTokens;

  /// `null` si on l'ignore.
  final bool? supportsTools;

  @override
  List<Object?> get props => [
    id,
    name,
    contextWindow,
    maxOutputTokens,
    supportsTools,
  ];
}

/// Modèles connus d'un fournisseur.
final class ModelCatalog extends ValueObject {
  const ModelCatalog(this.models, this.fetchedAt);

  /// Liste de secours, sans clé ni réseau.
  ModelCatalog.builtIn(AiProviderType type) : this(builtInModels[type]!, null);

  final List<LlmModel> models;

  /// `null` pour la liste de secours.
  final DateTime? fetchedAt;

  bool get isBuiltIn => fetchedAt == null;

  LlmModel? find(String id) =>
      models.where((model) => model.id == id).firstOrNull;

  @override
  List<Object?> get props => [models, fetchedAt];
}

/// Le premier de chaque liste est le modèle par défaut d'une nouvelle clé.
///
/// Relevé en décembre 2026. Une valeur dépassée ne gêne que hors ligne : la
/// liste du fournisseur la remplace dès qu'elle est lue.
const Map<AiProviderType, List<LlmModel>> builtInModels = {
  AiProviderType.claude: [
    LlmModel(
      id: 'claude-opus-5-6',
      name: 'Claude Opus 5.6',
      contextWindow: 1000000,
      maxOutputTokens: 128000,
      supportsTools: true,
    ),
    LlmModel(
      id: 'claude-sonnet-5-6',
      name: 'Claude Sonnet 5.6',
      contextWindow: 1000000,
      maxOutputTokens: 128000,
      supportsTools: true,
    ),
    LlmModel(
      id: 'claude-haiku-5-5',
      name: 'Claude Haiku 5.5',
      contextWindow: 1000000,
      supportsTools: true,
    ),
  ],
  AiProviderType.openai: [
    LlmModel(
      id: 'gpt-6.2-sol',
      name: 'GPT-6.2 Sol',
      contextWindow: 1050000,
      maxOutputTokens: 128000,
      supportsTools: true,
    ),
    LlmModel(
      id: 'gpt-6.3-astra',
      name: 'GPT-6.3 Astra',
      contextWindow: 1050000,
      maxOutputTokens: 128000,
      supportsTools: true,
    ),
    LlmModel(
      id: 'gpt-6-luna',
      name: 'GPT-6 Luna',
      contextWindow: 1050000,
      maxOutputTokens: 128000,
      supportsTools: true,
    ),
  ],
  AiProviderType.gemini: [
    LlmModel(
      id: 'gemini-3.8-flash',
      name: 'Gemini 3.8 Flash',
      supportsTools: true,
    ),
    LlmModel(
      id: 'gemini-4-argon',
      name: 'Gemini 4 Argon',
      contextWindow: 1048576,
      supportsTools: true,
    ),
  ],
};
