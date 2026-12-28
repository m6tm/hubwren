import 'dart:convert';

import '../../../core/errors/result.dart';
import 'llm_model.dart';

/// Un fournisseur d'IA, vu de façon identique quel que soit le service.
///
/// Règles communes, vérifiées par `test/support/llm_provider_contract.dart` :
/// - les paramètres d'un appel d'outil, reçus en morceaux, sont assemblés ;
/// - chaque appel a un identifiant unique, créé par l'app au besoin ;
/// - seuls les appels de [LlmDone] sont exécutables.
abstract interface class LlmProvider {
  /// Flux terminé par un seul [LlmDone] ou [LlmFailed]. Annuler l'abonnement
  /// coupe la connexion.
  Stream<LlmEvent> send(LlmRequest request);

  /// Modèles utilisables pour converser. Vérifie aussi la clé, sans rien
  /// générer.
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel});
}

class LlmRequest {
  const LlmRequest({
    required this.model,
    required this.messages,
    this.tools = const [],
    this.system,
    this.maxOutputTokens,
  });

  final String model;
  final String? system;
  final List<LlmMessage> messages;
  final List<LlmTool> tools;

  /// `null` : la limite choisie par l'adaptateur, que certains anciens modèles
  /// refusent. Donner celle de `LlmModel` quand elle est connue.
  final int? maxOutputTokens;

  LlmRequest copyWith({List<LlmMessage>? messages}) => LlmRequest(
    model: model,
    messages: messages ?? this.messages,
    tools: tools,
    system: system,
    maxOutputTokens: maxOutputTokens,
  );
}

class LlmTool {
  const LlmTool({
    required this.name,
    required this.description,
    required this.inputSchema,
  });

  /// Alias accepté par tous les fournisseurs, voir `ToolAliases`.
  final String name;
  final String description;

  /// Schéma du serveur MCP, que l'adaptateur simplifie au besoin.
  final Map<String, Object?> inputSchema;
}

sealed class LlmMessage {
  const LlmMessage();
}

final class LlmUserMessage extends LlmMessage {
  const LlmUserMessage(this.text);

  final String text;
}

final class LlmAssistantMessage extends LlmMessage {
  const LlmAssistantMessage({
    required this.text,
    this.toolCalls = const [],
    this.native,
  });

  final String text;
  final List<LlmToolCall> toolCalls;

  /// Contenu exact rendu par le fournisseur, à lui renvoyer tel quel. Un autre
  /// fournisseur l'ignore et repart de [text] et [toolCalls].
  final LlmNativeContent? native;
}

/// Une réponse à chaque appel du message précédent, toutes dans ce message.
final class LlmToolResultsMessage extends LlmMessage {
  const LlmToolResultsMessage(this.results);

  final List<LlmToolResult> results;
}

class LlmNativeContent {
  const LlmNativeContent(this.source, this.blocks);

  /// Fournisseur et modèle, comme `claude/claude-opus-5-6` : un autre modèle
  /// peut refuser ce contenu.
  final String source;
  final List<Map<String, Object?>> blocks;
}

class LlmToolCall {
  const LlmToolCall({
    required this.id,
    required this.name,
    required this.arguments,
    required this.rawArguments,
  });

  LlmToolCall.of({
    required this.id,
    required this.name,
    required Map<String, Object?> this.arguments,
  }) : rawArguments = jsonEncode(arguments);

  final String id;
  final String name;

  /// `null` si le modèle a produit un JSON invalide : ne pas exécuter.
  final Map<String, Object?>? arguments;
  final String rawArguments;
}

class LlmToolResult {
  const LlmToolResult({
    required this.callId,
    required this.content,
    this.isError = false,
    this.fromServer = false,
  });

  final String callId;
  final String content;
  final bool isError;

  /// Contenu écrit par un serveur, et non par l'app : à encadrer avant l'envoi,
  /// voir `fenceUntrusted`.
  final bool fromServer;
}

sealed class LlmEvent {
  const LlmEvent();
}

final class LlmTextDelta extends LlmEvent {
  const LlmTextDelta(this.text);

  final String text;
}

/// Le modèle commence à écrire un appel. Comme les deux événements suivants,
/// sert à l'affichage : l'appel n'est exécutable que s'il est dans [LlmDone].
final class LlmToolCallStarted extends LlmEvent {
  const LlmToolCallStarted(this.id, this.name);

  final String id;
  final String name;
}

final class LlmToolCallArgumentsDelta extends LlmEvent {
  const LlmToolCallArgumentsDelta(this.id, this.json);

  final String id;

  /// Morceau de JSON, incomplet pris seul.
  final String json;
}

final class LlmToolCallComplete extends LlmEvent {
  const LlmToolCallComplete(this.call);

  final LlmToolCall call;
}

/// Jetons consommés jusqu'ici ; remplace la valeur précédente.
final class LlmUsage extends LlmEvent {
  const LlmUsage({required this.inputTokens, required this.outputTokens});

  final int inputTokens;
  final int outputTokens;
}

/// Échec passager : nouvel essai dans [delay].
final class LlmRetrying extends LlmEvent {
  const LlmRetrying(this.failure, this.delay);

  final AppFailure failure;
  final Duration delay;
}

enum LlmStop { endTurn, toolUse, maxTokens, refusal, other }

final class LlmDone extends LlmEvent {
  const LlmDone({
    required this.stop,
    required this.message,
    required this.inputTokens,
    required this.outputTokens,
  });

  final LlmStop stop;

  /// `toolCalls` n'est rempli que si [stop] vaut [LlmStop.toolUse].
  final LlmAssistantMessage message;
  final int inputTokens;
  final int outputTokens;
}

final class LlmFailed extends LlmEvent {
  const LlmFailed(this.failure);

  final AppFailure failure;
}
