import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';
import '../../ai_providers/domain/ai_provider_config.dart';

final class Conversation extends ValueObject {
  Conversation({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.title = '',
    this.provider,
    this.model,
    Set<String> activeServerIds = const {},
    this.pinned = false,
    this.draft = '',
  }) : activeServerIds = Set.unmodifiable(activeServerIds);

  final String id;

  /// Vide tant que l'app n'a pas proposé de titre.
  final String title;

  /// `null` : fournisseur et modèle par défaut.
  final AiProviderType? provider;
  final String? model;
  final Set<String> activeServerIds;
  final bool pinned;
  final String draft;
  final DateTime createdAt;
  final DateTime updatedAt;

  Conversation copyWith({
    String? title,
    AiProviderType? Function()? provider,
    String? Function()? model,
    Set<String>? activeServerIds,
    bool? pinned,
    String? draft,
    DateTime? updatedAt,
  }) => Conversation(
    id: id,
    createdAt: createdAt,
    title: title ?? this.title,
    provider: provider == null ? this.provider : provider(),
    model: model == null ? this.model : model(),
    activeServerIds: activeServerIds ?? this.activeServerIds,
    pinned: pinned ?? this.pinned,
    draft: draft ?? this.draft,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    provider,
    model,
    activeServerIds,
    pinned,
    draft,
    createdAt,
    updatedAt,
  ];
}

abstract interface class ConversationRepository {
  /// Épinglées d'abord, puis de la plus récente à la plus ancienne. [search]
  /// filtre sur le titre.
  Stream<List<Conversation>> watchAll({String search = ''});

  Future<Result<Conversation?>> find(String id);

  Future<Result<void>> save(Conversation conversation);

  /// Supprime aussi ses messages.
  Future<Result<void>> delete(String id);
}
