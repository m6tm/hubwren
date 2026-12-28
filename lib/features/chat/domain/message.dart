import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';

enum MessageRole { user, assistant }

enum MessageStatus { streaming, complete, interrupted, failed }

/// Pourquoi une réponse s'arrête là, quand ce n'est pas sa fin naturelle.
enum MessageNotice {
  /// Longueur maximale atteinte.
  maxTokens,

  /// Le fournisseur a refusé de répondre.
  refusal,

  /// Trop d'étapes, ou trop de temps, pour un seul message.
  stepLimit,
  timeLimit,
}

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
    this.notice,
    this.omittedMessages = 0,
  }) : toolCalls = List.unmodifiable(toolCalls);

  final String id;
  final String conversationId;
  final MessageRole role;
  final String text;
  final List<ToolCall> toolCalls;
  final MessageStatus status;
  final NativeContent? native;
  final MessageNotice? notice;

  /// Anciens messages que le modèle n'a pas reçus, faute de place.
  final int omittedMessages;
  final DateTime createdAt;

  /// Reste quelque chose à finir : si l'app s'arrête, à corriger au démarrage.
  bool get isPending =>
      status == MessageStatus.streaming ||
      toolCalls.any((call) => !call.state.isFinal);

  Message copyWith({
    String? text,
    List<ToolCall>? toolCalls,
    MessageStatus? status,
    NativeContent? native,
    MessageNotice? notice,
    int? omittedMessages,
  }) => Message(
    id: id,
    conversationId: conversationId,
    role: role,
    createdAt: createdAt,
    text: text ?? this.text,
    toolCalls: toolCalls ?? this.toolCalls,
    status: status ?? this.status,
    native: native ?? this.native,
    notice: notice ?? this.notice,
    omittedMessages: omittedMessages ?? this.omittedMessages,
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
    notice,
    omittedMessages,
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

  /// Envoyé, mais sans réponse reçue : ne jamais rejouer seul.
  unknown;

  bool get isFinal => switch (this) {
    awaitingConfirmation || authorized || running => false,
    _ => true,
  };

  /// État à donner après un arrêt de l'app. Une confirmation en attente n'est
  /// jamais prise pour un accord.
  ToolCallState get recovered => switch (this) {
    awaitingConfirmation || authorized => cancelled,
    running => unknown,
    _ => this,
  };
}

/// Cause d'un appel sans résultat du serveur.
enum ToolProblem {
  /// Outil inconnu, ou d'un serveur qui n'est pas actif ici.
  unknownTool,

  /// Le modèle a écrit des paramètres illisibles.
  invalidArguments,
  offline,

  /// Le journal n'a pas pu être écrit : l'appel n'est pas parti.
  notRecorded,

  /// Le serveur ou le réseau a refusé l'appel.
  rejected,

  /// Parti, sans réponse.
  noAnswer,
}

final class ToolCall extends ValueObject {
  const ToolCall({
    required this.id,
    required this.serverId,
    required this.toolName,
    required this.arguments,
    this.serverName = '',
    this.state = ToolCallState.awaitingConfirmation,
    this.result,
    this.problem,
    this.duration,
  });

  /// Identifiant donné par le fournisseur d'IA.
  final String id;
  final String serverId;

  /// Gardé avec l'appel, pour rester lisible sans le serveur.
  final String serverName;
  final String toolName;
  final Map<String, Object?> arguments;
  final ToolCallState state;

  /// Contenu venu du serveur : jamais digne de confiance.
  final ToolResult? result;
  final ToolProblem? problem;
  final Duration? duration;

  ToolCall copyWith({
    ToolCallState? state,
    ToolResult? result,
    ToolProblem? problem,
    Duration? duration,
  }) => ToolCall(
    id: id,
    serverId: serverId,
    serverName: serverName,
    toolName: toolName,
    arguments: arguments,
    state: state ?? this.state,
    result: result ?? this.result,
    problem: problem ?? this.problem,
    duration: duration ?? this.duration,
  );

  @override
  List<Object?> get props => [
    id,
    serverId,
    serverName,
    toolName,
    arguments,
    state,
    result,
    problem,
    duration,
  ];
}

final class ToolResult extends ValueObject {
  const ToolResult(this.text, {this.isError = false});

  final String text;
  final bool isError;

  @override
  List<Object?> get props => [text, isError];
}

abstract interface class MessageRepository {
  /// Dans l'ordre de la conversation. [limit] ne garde que les derniers.
  Stream<List<Message>> watchConversation(String conversationId, {int? limit});

  Future<Result<List<Message>>> readConversation(String conversationId);

  Future<Result<void>> save(Message message);

  /// Tout ou rien.
  Future<Result<void>> saveAll(List<Message> messages);

  /// Au démarrage : marque comme interrompu ce que l'arrêt de l'app a coupé.
  Future<Result<void>> recover();

  Future<Result<void>> delete(String id);
}
