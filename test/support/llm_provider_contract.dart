import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/data/http_llm_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

typedef Json = Map<String, Object?>;

/// Appel écrit par le modèle ; [parts] sont les morceaux de son JSON.
typedef ScriptedCall = ({String id, String name, List<String> parts});

/// Ce que le service simulé répond, dans son propre format.
sealed class Script {
  const Script();
}

final class Reply extends Script {
  const Reply({this.text = const [], this.calls = const [], this.cut = false});

  final List<String> text;
  final List<ScriptedCall> calls;

  /// La connexion se ferme avant la fin.
  final bool cut;
}

/// Répond le premier texte, puis plus rien.
final class Hang extends Script {
  const Hang();
}

enum Failing { badKey, noCredit, tooManyRequests, down, tooLong, noModel }

final class Fails extends Script {
  const Fails(this.reason);

  final Failing reason;
}

/// Un adaptateur branché sur un service simulé.
abstract class Harness {
  LlmProvider build(List<Script> scripts);

  /// La connexion a bien été coupée par l'annulation.
  bool get closed;
}

/// Traduit les scripts dans le format d'un service.
abstract class Wire {
  LlmProvider create(ReadApiKey readKey, http.Client client);
  List<Json> events(Reply reply);
  (int, Json) error(Failing reason);
}

const testKey = 'cle-de-test-0123456789';

class HttpHarness implements Harness {
  HttpHarness(this.wire);

  final Wire wire;
  final List<Json> bodies = [];
  final List<http.BaseRequest> requests = [];

  @override
  bool closed = false;

  @override
  LlmProvider build(List<Script> scripts) {
    final queue = [...scripts];
    return wire.create(
      () async => const Ok(Secret(testKey)),
      MockClient.streaming((request, body) async {
        requests.add(request);
        final text = await body.bytesToString();
        bodies.add(text.isEmpty ? {} : jsonDecode(text) as Json);
        final script = queue.removeAt(0);
        switch (script) {
          case Reply():
            return http.StreamedResponse(chunks(sse(wire.events(script))), 200);
          case Hang():
            final stream = StreamController<List<int>>();
            // Comme le vrai client HTTP quand la demande est abandonnée.
            unawaited(
              (request as http.Abortable).abortTrigger!.then((_) {
                closed = true;
                stream.addError(http.RequestAbortedException(request.url));
                return stream.close();
              }),
            );
            for (final event in wire.events(
              const Reply(text: ['Début'], cut: true),
            )) {
              stream.add(utf8.encode(sse([event])));
            }
            return http.StreamedResponse(stream.stream, 200);
          case Fails(:final reason):
            final (status, error) = wire.error(reason);
            return http.StreamedResponse(chunks(jsonEncode(error)), status);
        }
      }),
    );
  }
}

String sse(List<Json> events) =>
    events.map((e) => 'event: x\ndata: ${jsonEncode(e)}\n\n').join();

/// Découpe en petits morceaux, y compris au milieu des accents.
Stream<List<int>> chunks(String body, [int size = 7]) async* {
  final bytes = utf8.encode(body);
  for (var i = 0; i < bytes.length; i += size) {
    yield bytes.sublist(i, (i + size).clamp(0, bytes.length));
  }
}

LlmRequest ask(List<LlmMessage> messages, {String model = 'modele'}) =>
    LlmRequest(
      model: model,
      system: 'Consigne',
      messages: messages,
      tools: const [
        LlmTool(
          name: 'notes__add',
          description: 'Ajoute',
          inputSchema: {
            'type': 'object',
            'properties': {
              'text': {'type': 'string'},
            },
          },
        ),
      ],
    );

/// Ce que tout fournisseur doit respecter. Réponses simulées : aucun de ces
/// tests n'appelle un vrai service.
void llmProviderContract(String name, Harness Function() create) {
  group('contrat, $name :', () {
    final hello = ask(const [LlmUserMessage('Bonjour')]);
    const add = (id: 'a1', name: 'notes__add', parts: ['{"text": "é', 'té"}']);

    Future<List<LlmEvent>> run(Script script) =>
        create().build([script]).send(hello).toList();

    test('texte en fragments', () async {
      final events = await run(const Reply(text: ['Bonjour à ', 'tous 👋']));
      expect(events.whereType<LlmTextDelta>().map((e) => e.text), [
        'Bonjour à ',
        'tous 👋',
      ]);
      final done = events.last as LlmDone;
      expect(done.stop, LlmStop.endTurn);
      expect(done.message.text, 'Bonjour à tous 👋');
      expect(done.message.toolCalls, isEmpty);
      expect(done.inputTokens, greaterThan(0));
      expect(events.whereType<LlmUsage>(), isNotEmpty);
    });

    test('un appel : début, paramètres, fin, puis appel exécutable', () async {
      final events = await run(const Reply(text: ['Je note.'], calls: [add]));
      final call = (events.last as LlmDone).message.toolCalls.single;
      expect((events.last as LlmDone).stop, LlmStop.toolUse);
      expect(call.name, 'notes__add');
      expect(call.arguments, {'text': 'été'});
      final started = events.whereType<LlmToolCallStarted>().single;
      expect((started.id, started.name), (call.id, call.name));
      final fragments = events.whereType<LlmToolCallArgumentsDelta>();
      expect(fragments.map((e) => e.id).toSet(), {call.id});
      expect(jsonDecode(fragments.map((e) => e.json).join()), call.arguments);
      expect(events.whereType<LlmToolCallComplete>().single.call.id, call.id);
    });

    test('appels parallèles : identifiants distincts, ordre gardé', () async {
      final events = await run(
        const Reply(
          calls: [
            add,
            (id: 'a2', name: 'notes__add', parts: ['{"text": "2"}']),
          ],
        ),
      );
      final calls = (events.last as LlmDone).message.toolCalls;
      expect(calls.map((c) => c.arguments!['text']), ['été', '2']);
      expect(calls.map((c) => c.id).toSet(), hasLength(2));
    });

    test('appels enchaînés, puis réponse', () async {
      final provider = create().build(const [
        Reply(calls: [add]),
        Reply(
          calls: [
            (id: 'b1', name: 'notes__add', parts: ['{}']),
          ],
        ),
        Reply(text: ['Fini']),
      ]);
      final messages = <LlmMessage>[const LlmUserMessage('Note deux fois')];
      final ids = <String>{};
      late LlmDone done;
      for (var turn = 0; turn < 3; turn++) {
        done = await provider.send(ask([...messages])).last as LlmDone;
        messages.add(done.message);
        if (done.message.toolCalls.isEmpty) break;
        messages.add(
          LlmToolResultsMessage([
            for (final call in done.message.toolCalls)
              LlmToolResult(callId: call.id, content: 'ok'),
          ]),
        );
        ids.addAll(done.message.toolCalls.map((c) => c.id));
      }
      expect(done.message.text, 'Fini');
      expect(ids, hasLength(2));
    });

    for (final (reason, matcher) in [
      (Failing.badKey, isA<AiKeyInvalid>()),
      (Failing.noCredit, isA<AiQuotaExceeded>()),
      (Failing.tooManyRequests, isA<RateLimited>()),
      (Failing.down, isA<ServiceUnavailable>()),
      (Failing.tooLong, isA<AiContextTooLong>()),
      (Failing.noModel, isA<AiModelUnknown>()),
    ]) {
      test('échec ${reason.name}', () async {
        final events = await run(Fails(reason));
        expect(events, hasLength(1));
        expect((events.single as LlmFailed).failure, matcher);
      });
    }

    test('coupure en cours de réponse : aucun appel exécutable', () async {
      final events = await run(
        const Reply(text: ['Début'], calls: [add], cut: true),
      );
      expect(events.whereType<LlmDone>(), isEmpty);
      expect((events.last as LlmFailed).failure, isA<ConnectionLost>());
    });

    test('annulation : connexion coupée, plus aucun événement', () async {
      final harness = create();
      final events = <LlmEvent>[];
      final started = Completer<void>();
      final subscription = harness.build(const [Hang()]).send(hello).listen((
        event,
      ) {
        events.add(event);
        if (event is LlmTextDelta && !started.isCompleted) started.complete();
      });
      await started.future;
      await subscription.cancel();
      final received = events.length;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(events, hasLength(received));
      expect(harness.closed, true);
    });
  });
}
