import 'dart:convert';
import 'dart:math';

import 'llm_provider.dart';

/// Fait tenir une demande dans la fenêtre du modèle. L'historique enregistré
/// n'est jamais modifié.
class ContextWindow {
  ContextWindow({
    int? tokens,
    this.maxResultLength = 40000,
    this.charactersPerToken = 3,
  }) : tokens = tokens ?? _unknownWindow;

  /// Prudent quand le fournisseur ne donne pas la taille de sa fenêtre.
  static const _unknownWindow = 128000;

  final int tokens;

  /// Longueur au-delà de laquelle un résultat d'outil est toujours tronqué.
  final int maxResultLength;

  /// Estimation, à affiner avec [learn].
  double charactersPerToken;

  /// Corrige l'estimation avec ce que le fournisseur a compté.
  void learn(LlmRequest request, int inputTokens) {
    // Une courte demande dit peu de chose des suivantes.
    if (inputTokens < 500) return;
    final measured = _length(request) / inputTokens;
    charactersPerToken = ((charactersPerToken + measured) / 2).clamp(1.5, 5);
  }

  int estimate(LlmRequest request) =>
      (_length(request) / charactersPerToken).ceil();

  /// Dans l'ordre : tronque les très gros résultats, retire les plus anciens
  /// tours, réduit les résultats restants, puis retire les premiers appels
  /// d'outils du tour en cours. Un appel part toujours avec son résultat.
  FittedRequest fit(LlmRequest request) {
    final reserved = min(request.maxOutputTokens ?? 32000, tokens ~/ 4);
    bool fits(List<LlmMessage> messages) =>
        estimate(request.copyWith(messages: messages)) <= tokens - reserved;
    FittedRequest result(List<LlmMessage> messages, int omitted) =>
        FittedRequest(request.copyWith(messages: messages), omitted);

    final all = _truncate(request.messages, maxResultLength);
    if (fits(all)) return result(all, 0);

    final starts = [
      for (final (index, message) in all.indexed)
        if (message is LlmUserMessage) index,
    ];
    if (starts.isEmpty) return result(all, 0);
    final first = starts.first;
    List<LlmMessage> from(int start) => start == first
        ? all
        : [_withNotice(all[first], start - first - 1), ...all.sublist(start)];
    for (final start in starts.skip(1)) {
      final messages = from(start);
      if (fits(messages)) return result(messages, start - first - 1);
    }

    final last = starts.last;
    final omitted = last == first ? 0 : last - first - 1;
    var messages = from(last);
    for (final limit in [8000, 2000]) {
      messages = _truncate(messages, min(limit, maxResultLength));
      if (fits(messages)) return result(messages, omitted);
    }

    // Le tour en cours, à lui seul, est trop long.
    final head = messages.lastIndexWhere((m) => m is LlmUserMessage) + 1;
    var dropped = 0;
    while (!fits(messages)) {
      final next = messages.indexWhere(
        (m) => m is LlmAssistantMessage,
        head + 1,
      );
      if (next < 0) break;
      dropped += next - head;
      messages = [...messages.sublist(0, head), ...messages.sublist(next)];
    }
    if (dropped > 0) {
      messages[head - 1] = _withNotice(messages[head - 1], dropped);
    }
    return result(messages, omitted + dropped);
  }

  static LlmMessage _withNotice(LlmMessage message, int omitted) =>
      LlmUserMessage(
        '${(message as LlmUserMessage).text}\n\n'
        '[$omitted messages suivants omis, faute de place]',
      );

  static List<LlmMessage> _truncate(List<LlmMessage> messages, int limit) => [
    for (final message in messages)
      if (message is LlmToolResultsMessage)
        LlmToolResultsMessage([
          for (final result in message.results)
            LlmToolResult(
              callId: result.callId,
              content: truncateResult(result.content, limit),
              isError: result.isError,
              fromServer: result.fromServer,
            ),
        ])
      else
        message,
  ];

  static int _length(LlmRequest request) {
    var total = request.system?.length ?? 0;
    for (final tool in request.tools) {
      total +=
          tool.name.length +
          tool.description.length +
          jsonEncode(tool.inputSchema).length;
    }
    for (final message in request.messages) {
      total += switch (message) {
        LlmUserMessage(:final text) => text.length,
        LlmAssistantMessage(:final native?) => jsonEncode(native.blocks).length,
        LlmAssistantMessage(:final text, :final toolCalls) => toolCalls.fold(
          text.length,
          (sum, call) => sum + call.name.length + call.rawArguments.length,
        ),
        LlmToolResultsMessage(:final results) => results.fold(
          0,
          (sum, result) => sum + result.content.length,
        ),
      };
    }
    return total;
  }
}

class FittedRequest {
  const FittedRequest(this.request, this.omittedMessages);

  final LlmRequest request;

  /// Messages laissés de côté, à signaler à l'utilisateur.
  final int omittedMessages;
}

/// Garde le début de [text] et dit combien de caractères manquent.
String truncateResult(String text, int limit) {
  final notice = _notice.firstMatch(text);
  final body = notice == null ? text : text.substring(0, notice.start);
  if (body.length <= limit) return text;
  var end = limit;
  // Ne pas couper un caractère codé sur deux unités, comme un emoji.
  if (end > 0 && (body.codeUnitAt(end - 1) & 0xfc00) == 0xd800) end--;
  final missing =
      body.length - end + (notice == null ? 0 : int.parse(notice[1]!));
  return '${body.substring(0, end)}\n'
      '[résultat tronqué : $missing caractères omis]';
}

/// Mention d'une première troncature, à refaire plutôt qu'à empiler.
final _notice = RegExp(r'\n\[résultat tronqué : (\d+) caractères omis\]$');
