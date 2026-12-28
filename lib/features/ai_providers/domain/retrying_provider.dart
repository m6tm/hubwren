import 'dart:async';
import 'dart:math';

import '../../../core/errors/result.dart';
import 'llm_model.dart';
import 'llm_provider.dart';

/// Relance une demande après un échec passager.
///
/// Jamais une fois qu'un morceau de réponse a été rendu, ni quand la demande
/// porte le résultat d'un outil déjà exécuté : l'utilisateur décide alors.
class RetryingLlmProvider implements LlmProvider {
  RetryingLlmProvider(
    this._inner, {
    this.maxAttempts = 3,
    this.longestWait = const Duration(seconds: 60),
    double Function()? random,
  }) : _random = random ?? Random().nextDouble;

  final LlmProvider _inner;
  final int maxAttempts;

  /// Un délai demandé plus long est laissé à l'utilisateur.
  final Duration longestWait;
  final double Function() _random;

  @override
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel}) =>
      _inner.listModels(cancel: cancel);

  @override
  Stream<LlmEvent> send(LlmRequest request) {
    final mayRetry = request.messages.lastOrNull is! LlmToolResultsMessage;
    StreamSubscription<LlmEvent>? running;
    Timer? waiting;
    late final StreamController<LlmEvent> out;

    void attempt(int number) {
      var answered = false;
      running = _inner.send(request).listen((event) {
        if (event case LlmFailed(:final failure)
            when mayRetry && !answered && number < maxAttempts) {
          if (_delay(failure, number) case final delay?) {
            unawaited(running?.cancel());
            out.add(LlmRetrying(failure, delay));
            waiting = Timer(delay, () => attempt(number + 1));
            return;
          }
        }
        answered |= event is! LlmUsage;
        out.add(event);
        if (event is LlmDone || event is LlmFailed) unawaited(out.close());
      });
    }

    out = StreamController(
      onListen: () => attempt(1),
      onCancel: () {
        waiting?.cancel();
        return running?.cancel();
      },
    );
    return out.stream;
  }

  /// `null` si un nouvel essai est inutile.
  Duration? _delay(AppFailure failure, int attempt) {
    if (failure case RateLimited(retryAfter: final asked?)) {
      return asked <= longestWait ? asked : null;
    }
    final transient =
        failure is RateLimited ||
        failure is ServiceUnavailable ||
        failure is ConnectionLost;
    if (!transient) return null;
    // Un décalage au hasard évite que tous les téléphones reviennent ensemble.
    return Duration(seconds: min(8, 1 << (attempt - 1))) * (1 + _random() / 4);
  }
}
