import '../../../core/errors/result.dart';

/// Un fournisseur d'IA. [send] rend un flux qui se termine toujours par un
/// [LlmDone] ou un [LlmFailed]. Annuler l'abonnement coupe la requête.
abstract interface class LlmProvider {
  Stream<LlmEvent> send(LlmRequest request);
}

class LlmRequest {
  const LlmRequest({
    required this.messages,
    this.tools = const [],
    this.system,
  });

  final String? system;

  /// À faire grandir par la fin uniquement : modifier un ancien message rend
  /// invalides les blocs de réflexion qui le suivent.
  final List<LlmMessage> messages;
  final List<LlmTool> tools;
}

class LlmTool {
  const LlmTool({
    required this.name,
    required this.description,
    required this.inputSchema,
  });

  /// Lettres, chiffres, `_` et `-`, 64 caractères au plus.
  final String name;
  final String description;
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
  const LlmNativeContent(this.provider, this.blocks);

  final String provider;
  final List<Map<String, Object?>> blocks;
}

class LlmToolCall {
  const LlmToolCall({
    required this.id,
    required this.name,
    required this.arguments,
    required this.rawArguments,
  });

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
  });

  final String callId;
  final String content;
  final bool isError;
}

sealed class LlmEvent {
  const LlmEvent();
}

final class LlmTextDelta extends LlmEvent {
  const LlmTextDelta(this.text);

  final String text;
}

/// Le modèle commence à écrire un appel. Pour l'affichage seulement : seuls les
/// appels de [LlmDone] sont complets et exécutables.
final class LlmToolCallStarted extends LlmEvent {
  const LlmToolCallStarted(this.name);

  final String name;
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

  final LlmFailure failure;
}

sealed class LlmFailure extends AppFailure {
  const LlmFailure([super.detail]);
}

/// Clé absente, fausse ou sans droit.
final class LlmAuthFailure extends LlmFailure {
  const LlmAuthFailure([super.detail]);
}

final class LlmRateLimited extends LlmFailure {
  const LlmRateLimited({this.retryAfter, String? detail}) : super(detail);

  final Duration? retryAfter;
}

/// Panne ou surcharge passagère du fournisseur.
final class LlmUnavailable extends LlmFailure {
  const LlmUnavailable([super.detail]);
}

/// Réseau absent, ou coupé pendant la réponse.
final class LlmNetworkFailure extends LlmFailure {
  const LlmNetworkFailure([super.detail]);
}

/// Requête refusée : la renvoyer telle quelle échouera encore.
final class LlmInvalidRequest extends LlmFailure {
  const LlmInvalidRequest([super.detail]);
}
