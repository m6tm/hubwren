import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';

enum MessageRole { user, assistant }

enum MessageStatus { streaming, complete, interrupted, failed }

/// Une prise de parole, dans un format indépendant du fournisseur d'IA. Les
/// résultats d'outils sont rangés avec l'appel qui les a produits.
final class Message extends ValueObject {
  Message({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.createdAt,
    this.text = '',
    List<ToolCall> toolCalls = const [],
    this.status = MessageStatus.complete,
    this.native,
  }) : toolCalls = List.unmodifiable(toolCalls);

  final String id;
  final String conversationId;
  final MessageRole role;
  final String text;
  final List<ToolCall> toolCalls;
  final MessageStatus status;
  final NativeContent? native;
  final DateTime createdAt;

  Message copyWith({
    String? text,
    List<ToolCall>? toolCalls,
    MessageStatus? status,
    NativeContent? native,
  }) => Message(
    id: id,
    conversationId: conversationId,
    role: role,
    createdAt: createdAt,
    text: text ?? this.text,
    toolCalls: toolCalls ?? this.toolCalls,
    status: status ?? this.status,
    native: native ?? this.native,
  );

  @override
  List<Object?> get props => [
    id,
    conversationId,
    role,
    text,
    toolCalls,
    status,
    native,
    createdAt,
  ];
}

/// Contenu exact d'une réponse, à renvoyer tel quel au même fournisseur. Les
/// autres l'ignorent.
final class NativeContent extends ValueObject {
  const NativeContent(this.provider, this.blocks);

  final String provider;
  final List<Map<String, Object?>> blocks;

  @override
  List<Object?> get props => [provider, blocks];
}

enum ToolCallState {
  awaitingConfirmation,
  authorized,

  /// Écrit avant l'envoi au serveur.
  running,
  done,
  failed,
  refused,
  blocked,
  cancelled,

  /// L'app s'est arrêtée pendant l'exécution : ne jamais rejouer seul.
  unknown,
}

final class ToolCall extends ValueObject {
  const ToolCall({
    required this.id,
    required this.serverId,
    required this.toolName,
    required this.arguments,
    this.state = ToolCallState.awaitingConfirmation,
    this.result,
  });

  /// Identifiant donné par le fournisseur d'IA.
  final String id;
  final String serverId;
  final String toolName;
  final Map<String, Object?> arguments;
  final ToolCallState state;
  final ToolResult? result;

  ToolCall copyWith({ToolCallState? state, ToolResult? result}) => ToolCall(
    id: id,
    serverId: serverId,
    toolName: toolName,
    arguments: arguments,
    state: state ?? this.state,
    result: result ?? this.result,
  );

  @override
  List<Object?> get props => [id, serverId, toolName, arguments, state, result];
}

final class ToolResult extends ValueObject {
  const ToolResult(this.text, {this.isError = false});

  final String text;
  final bool isError;

  @override
  List<Object?> get props => [text, isError];
}

abstract interface class MessageRepository {
  /// Dans l'ordre de la conversation.
  Stream<List<Message>> watchConversation(String conversationId);

  Future<Result<List<Message>>> readConversation(String conversationId);

  Future<Result<void>> save(Message message);

  Future<Result<void>> delete(String id);
}
