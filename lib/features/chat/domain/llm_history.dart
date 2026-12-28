import '../../ai_providers/domain/llm_provider.dart';
import '../../ai_providers/domain/tool_aliases.dart';
import 'message.dart';

/// Traduit une conversation enregistrée pour n'importe quel fournisseur.
///
/// Les fournisseurs exigent un résultat pour chaque appel : un appel sans
/// résultat enregistré reçoit une explication à la place.
List<LlmMessage> toLlmMessages(List<Message> messages, ToolAliases aliases) => [
  for (final message in messages) ..._convert(message, aliases),
];

Iterable<LlmMessage> _convert(Message message, ToolAliases aliases) sync* {
  if (message.role == MessageRole.user) {
    yield LlmUserMessage(message.text);
    return;
  }
  // Une réponse coupée garde son texte, mais ses appels n'ont pas été lancés.
  final complete = message.status == MessageStatus.complete;
  final calls = complete ? message.toolCalls : const <ToolCall>[];
  if (message.text.trim().isEmpty && calls.isEmpty) return;
  yield LlmAssistantMessage(
    text: message.text,
    toolCalls: [
      for (final call in calls)
        LlmToolCall.of(
          id: call.id,
          name:
              aliases.of(call.serverId, call.toolName) ??
              ToolAliases.retired(call.toolName),
          arguments: call.arguments,
        ),
    ],
    native: switch (message.native) {
      final native? when complete => LlmNativeContent(
        native.provider,
        native.blocks,
      ),
      _ => null,
    },
  );
  if (calls.isEmpty) return;
  yield LlmToolResultsMessage([
    for (final call in calls)
      LlmToolResult(
        callId: call.id,
        content: call.result?.text ?? _missing(call),
        isError: call.result?.isError ?? true,
        fromServer: call.result != null,
      ),
  ]);
}

String _missing(ToolCall call) => switch (call.problem) {
  ToolProblem.unknownTool =>
    "Cet outil n'existe pas ou n'est pas actif dans cette conversation.",
  ToolProblem.invalidArguments =>
    'Les paramètres ne sont pas un objet JSON valide. Rien exécuté.',
  ToolProblem.offline => "Le serveur n'est pas connecté. Rien exécuté.",
  ToolProblem.notRecorded => "L'app n'a pas pu lancer cet appel.",
  ToolProblem.rejected => "Le serveur a refusé l'appel.",
  // Le modèle ne doit pas croire que rien ne s'est passé.
  ToolProblem.noAnswer => _unknown,
  null => switch (call.state) {
    ToolCallState.refused => "L'utilisateur a refusé cet appel.",
    ToolCallState.blocked => "Cet outil est bloqué par l'utilisateur.",
    ToolCallState.cancelled =>
      "L'utilisateur a arrêté avant cet appel. Rien exécuté.",
    ToolCallState.unknown || ToolCallState.running => _unknown,
    _ => "Cet appel n'a pas été exécuté.",
  },
};

const _unknown =
    "Résultat inconnu : l'appel a pu être exécuté. Ne pas le relancer sans "
    "demander à l'utilisateur.";
