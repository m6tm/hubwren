import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';
import '../../chat/domain/message.dart';

enum ActionOrigin { model, manual }

/// Ce qui a permis l'exécution.
enum ActionApproval {
  /// Accord donné pour cet appel.
  once,

  /// Règle « toujours autoriser ».
  rule,
}

/// Trace d'un appel d'outil. Reste lisible après la suppression du serveur,
/// d'où la copie de son nom.
final class ActionLogEntry extends ValueObject {
  const ActionLogEntry({
    required this.id,
    required this.serverId,
    required this.serverName,
    required this.toolName,
    required this.arguments,
    required this.origin,
    required this.state,
    required this.startedAt,
    this.result,
    this.problem,
    this.approval,
    this.conversationId,
    this.duration,
  });

  final String id;
  final String serverId;
  final String serverName;
  final String toolName;

  /// Les secrets reconnus sont masqués à l'enregistrement.
  final Map<String, Object?> arguments;
  final ActionOrigin origin;
  final ToolCallState state;
  final DateTime startedAt;
  final String? result;
  final ToolProblem? problem;
  final ActionApproval? approval;

  /// Conversation d'origine, qui a pu être supprimée depuis.
  final String? conversationId;
  final Duration? duration;

  ActionLogEntry copyWith({
    ToolCallState? state,
    String? result,
    ToolProblem? problem,
    Duration? duration,
  }) => ActionLogEntry(
    id: id,
    serverId: serverId,
    serverName: serverName,
    toolName: toolName,
    arguments: arguments,
    origin: origin,
    state: state ?? this.state,
    startedAt: startedAt,
    result: result ?? this.result,
    problem: problem ?? this.problem,
    approval: approval,
    conversationId: conversationId,
    duration: duration ?? this.duration,
  );

  @override
  List<Object?> get props => [
    id,
    serverId,
    serverName,
    toolName,
    arguments,
    origin,
    state,
    startedAt,
    result,
    problem,
    approval,
    conversationId,
    duration,
  ];
}

class ActionLogFilter {
  const ActionLogFilter({
    this.tool = '',
    this.serverId,
    this.states = const {},
    this.since,
  });

  /// Partie du nom de l'outil.
  final String tool;
  final String? serverId;

  /// Vide : tous les états.
  final Set<ToolCallState> states;
  final DateTime? since;

  bool get isEmpty =>
      tool.isEmpty && serverId == null && states.isEmpty && since == null;
}

abstract interface class ActionLogRepository {
  /// De la plus récente à la plus ancienne.
  Stream<List<ActionLogEntry>> watch({
    ActionLogFilter filter = const ActionLogFilter(),
    int limit = 100,
  });

  /// Masque les secrets reconnus et tronque les très longs contenus.
  Future<Result<void>> save(ActionLogEntry entry);

  /// Au démarrage : un appel resté « en cours » a une issue inconnue.
  Future<Result<void>> recover();

  Future<Result<void>> deleteBefore(DateTime date);

  Future<Result<void>> clear();
}
