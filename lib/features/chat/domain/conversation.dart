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

/// Une ligne de la liste des conversations.
final class ConversationSummary extends ValueObject {
  const ConversationSummary(this.conversation, {this.excerpt = ''});

  final Conversation conversation;

  /// Passage trouvé par la recherche, sinon début du dernier message.
  final String excerpt;

  @override
  List<Object?> get props => [conversation, excerpt];
}

abstract interface class ConversationRepository {
  /// Épinglées d'abord, puis de la plus récente à la plus ancienne. [search]
  /// porte sur le titre et les messages, sans tenir compte des accents.
  Stream<List<ConversationSummary>> watchAll({String search = '', int? limit});

  /// `null` si elle n'existe pas ou plus.
  Stream<Conversation?> watch(String id);

  Future<Result<Conversation?>> find(String id);

  Future<Result<void>> save(Conversation conversation);

  /// Relit puis enregistre d'un seul tenant : deux écrans peuvent modifier la
  /// même conversation. Sans effet si elle n'existe plus.
  Future<Result<void>> update(
    String id,
    Conversation Function(Conversation conversation) change,
  );

  /// Supprime aussi ses messages.
  Future<Result<void>> delete(String id);

  /// Retire une conversation ouverte puis quittée sans rien écrire.
  Future<Result<void>> deleteIfBlank(String id);
}
