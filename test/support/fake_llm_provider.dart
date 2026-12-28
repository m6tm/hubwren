import 'dart:async';

import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

/// Fournisseur en mémoire : rejoue une liste d'événements par demande. Sans
/// `LlmDone` ni `LlmFailed` à la fin, la réponse reste ouverte.
class FakeLlmProvider implements LlmProvider {
  FakeLlmProvider([this.replies = const []]);

  List<List<LlmEvent>> replies;
  final List<LlmRequest> requests = [];
  int cancelled = 0;

  Result<List<LlmModel>> models = const Ok([
    LlmModel(id: 'm1', name: 'Modèle 1', supportsTools: true),
    LlmModel(id: 'm2', name: 'Modèle 2'),
  ]);
  int listed = 0;

  /// Retient [listModels] jusqu'à l'annulation.
  bool waits = false;

  @override
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel}) async {
    listed++;
    if (waits) {
      await cancel;
      return const Err(Cancelled());
    }
    return models;
  }

  @override
  Stream<LlmEvent> send(LlmRequest request) {
    requests.add(request);
    final events = replies[(requests.length - 1).clamp(0, replies.length - 1)];
    var ended = false;
    late final StreamController<LlmEvent> out;
    out = StreamController(
      onListen: () {
        for (final event in events) {
          out.add(event);
          if (event is LlmDone || event is LlmFailed) {
            ended = true;
            unawaited(out.close());
          }
        }
      },
      onCancel: () {
        if (!ended) cancelled++;
      },
    );
    return out.stream;
  }
}
