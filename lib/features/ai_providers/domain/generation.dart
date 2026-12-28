import 'dart:async';

import '../../../core/errors/result.dart';
import 'llm_provider.dart';

enum GenerationEnd {
  complete,

  /// Arrêtée par l'utilisateur, ou coupée après un début de réponse.
  interrupted,

  /// Aucun texte reçu.
  failed,
}

class GenerationResult {
  const GenerationResult({
    required this.end,
    required this.text,
    this.done,
    this.failure,
  });

  final GenerationEnd end;

  /// Tout le texte reçu, même en cas d'interruption.
  final String text;

  /// Présent seulement si [end] vaut [GenerationEnd.complete].
  final LlmDone? done;
  final AppFailure? failure;

  /// Vide dès que la réponse n'est pas arrivée entière.
  List<LlmToolCall> get toolCalls => done?.message.toolCalls ?? const [];
}

/// Une réponse en cours. Garde le texte reçu quoi qu'il arrive.
class Generation {
  Generation(
    LlmProvider provider,
    LlmRequest request, {
    void Function(LlmEvent event)? onEvent,
  }) {
    _running = provider.send(request).listen((event) {
      if (_result.isCompleted) return;
      if (event is LlmTextDelta) _text.write(event.text);
      onEvent?.call(event);
      switch (event) {
        case LlmDone():
          _finish(GenerationEnd.complete, done: event);
        case LlmFailed(:final failure):
          _finish(
            _text.isEmpty ? GenerationEnd.failed : GenerationEnd.interrupted,
            failure: failure,
          );
        default:
      }
    });
  }

  late final StreamSubscription<LlmEvent> _running;
  final _text = StringBuffer();
  final _result = Completer<GenerationResult>();

  String get text => _text.toString();

  Future<GenerationResult> get result => _result.future;

  /// Coupe la connexion et garde le texte déjà reçu.
  void stop() {
    if (_result.isCompleted) return;
    _finish(GenerationEnd.interrupted, failure: const Cancelled());
    unawaited(_running.cancel());
  }

  void _finish(GenerationEnd end, {LlmDone? done, AppFailure? failure}) =>
      _result.complete(
        GenerationResult(end: end, text: text, done: done, failure: failure),
      );
}
