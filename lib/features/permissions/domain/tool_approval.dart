import 'dart:async';

import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/mcp_server.dart';

enum ApprovalAnswer {
  allowOnce,
  alwaysAllow,
  refuse,
  block,

  /// L'opération a été arrêtée avant toute réponse.
  cancelled,
}

/// Une confirmation en attente, liée à un seul appel. Rien ne part sans
/// [answer] ; aucun délai n'accepte à la place de l'utilisateur.
class ToolApproval {
  ToolApproval({
    required this.server,
    required this.tool,
    required this.arguments,
    this.toolChanged = false,
    this.position = 1,
    this.total = 1,
    this.fromResults = const [],
  });

  final McpServer server;
  final McpTool tool;

  /// L'objet même qui sera envoyé, non modifiable.
  final Map<String, Object?> arguments;

  /// L'outil a changé depuis un accord permanent, qui ne vaut plus.
  final bool toolChanged;

  /// Rang parmi les appels demandés ensemble.
  final int position;
  final int total;

  /// Paramètres qui semblent recopiés d'un résultat d'outil : signe possible
  /// d'une consigne glissée par un serveur.
  final List<String> fromResults;

  final _answer = Completer<ApprovalAnswer>();

  bool get isAnswered => _answer.isCompleted;

  Future<ApprovalAnswer> get answered => _answer.future;

  void answer(ApprovalAnswer answer) {
    if (!isAnswered) _answer.complete(answer);
  }
}
