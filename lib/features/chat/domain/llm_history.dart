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
        content: call.result?.text ?? _missing(call.state),
        isError: call.result?.isError ?? true,
      ),
  ]);
}

String _missing(ToolCallState state) => switch (state) {
  ToolCallState.refused => "L'utilisateur a refusé cet appel.",
  ToolCallState.blocked => "Cet outil est bloqué par l'utilisateur.",
  ToolCallState.cancelled => "L'utilisateur a annulé cet appel.",
  // Le modèle ne doit pas croire que rien ne s'est passé.
  ToolCallState.unknown || ToolCallState.running =>
    "Résultat inconnu : l'appel a pu être exécuté. Ne pas le relancer sans "
        "demander à l'utilisateur.",
  _ => "Cet appel n'a pas été exécuté.",
};
