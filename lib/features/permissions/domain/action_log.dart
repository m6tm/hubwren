import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';
import '../../chat/domain/message.dart';

enum ActionOrigin { model, manual }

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
  final Duration? duration;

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
    duration,
  ];
}

abstract interface class ActionLogRepository {
  /// De la plus récente à la plus ancienne.
  Stream<List<ActionLogEntry>> watchRecent({int limit = 100});

  Future<Result<void>> save(ActionLogEntry entry);

  Future<Result<void>> clear();
}
