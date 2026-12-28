import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/data/openai_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

import '../support/llm_provider_contract.dart';
import 'openai_wire.dart';

void main() {
  OpenAiProvider answering(
    String body, {
    int status = 200,
    Map<String, String> headers = const {},
  }) => OpenAiProvider(
    readKey: () async => const Ok(Secret(testKey)),
    client: MockClient(
      (_) async => http.Response(body, status, headers: headers),
    ),
  );
  Future<List<LlmEvent>> run(OpenAiProvider provider) =>
      provider.send(ask(const [LlmUserMessage('a')])).toList();

  test(
    'demande : rien n’est conservé, réflexion renvoyée telle quelle',
    () async {
      final harness = HttpHarness(OpenAiWire());
      final provider = harness.build(const [
        Reply(
          calls: [
            (id: 'a1', name: 'notes__add', parts: ['{}']),
          ],
        ),
        Reply(text: ['ok']),
        Reply(text: ['ok']),
      ]);
      const question = LlmUserMessage('a');
      final first = await provider.send(ask(const [question])).last as LlmDone;
      final next = [
        question,
        first.message,
        const LlmToolResultsMessage([
          LlmToolResult(callId: 'a1', content: 'panne', isError: true),
        ]),
      ];
      await provider.send(ask(next)).drain<void>();
      await provider.send(ask(next, model: 'autre')).drain<void>();

      final [one, two, three] = harness.bodies;
      expect(
        harness.requests.first.headers['authorization'],
        'Bearer $testKey',
      );
      expect(one['store'], false);
      expect(one['instructions'], 'Consigne');
      expect((one['tools']! as List<Object?>).single, {
        'type': 'function',
        'name': 'notes__add',
        'description': 'Ajoute',
        'parameters': {
          'type': 'object',
          'properties': {
            'text': {'type': 'string'},
          },
        },
        'strict': false,
      });
      List<Object?> types(Json body) => [
        for (final item in (body['input']! as List<Object?>).cast<Json>())
          item['type'] ?? item['role'],
      ];
      expect(types(two), [
        'user',
        'reasoning',
        'function_call',
        'function_call_output',
      ]);
      expect((two['input']! as List<Object?>).last, {
        'type': 'function_call_output',
        'call_id': 'a1',
        'output': 'Erreur : panne',
      });
      // Un autre modèle ne peut pas relire cette réflexion.
      expect(types(three), ['user', 'function_call', 'function_call_output']);
    },
  );

  test('réponse incomplète ou refusée : aucun appel exécutable', () async {
    const call = {
      'type': 'response.output_item.done',
      'output_index': 0,
      'item': {
        'type': 'function_call',
        'call_id': 'a',
        'name': 'x',
        'arguments': '{}',
      },
    };
    for (final (reason, stop) in [
      ('max_output_tokens', LlmStop.maxTokens),
      ('content_filter', LlmStop.refusal),
    ]) {
      final events = await run(
        answering(
          sse([
            call,
            {
              'type': 'response.incomplete',
              'response': {
                'status': 'incomplete',
                'incomplete_details': {'reason': reason},
              },
            },
          ]),
        ),
      );
      final done = events.last as LlmDone;
      expect(done.stop, stop);
      expect(done.message.toolCalls, isEmpty);
      expect(done.message.native, isNull);
    }
  });

  test('erreurs en cours de flux et délai conseillé', () async {
    Future<AppFailure> failure(OpenAiProvider provider) async =>
        ((await run(provider)).last as LlmFailed).failure;
    expect(
      await failure(
        answering(
          sse([
            {
              'type': 'response.failed',
              'response': {
                'error': {'code': 'server_error', 'message': 'x'},
              },
            },
          ]),
        ),
      ),
      isA<ServiceUnavailable>(),
    );
    expect(
      await failure(
        answering(
          sse([
            {'type': 'error', 'code': 'insufficient_quota', 'message': 'x'},
          ]),
        ),
      ),
      isA<AiQuotaExceeded>(),
    );
    final limited = await failure(
      answering(
        '{"error":{"code":"rate_limit_exceeded","message":"$testKey"}}',
        status: 429,
        headers: {'retry-after': '3'},
      ),
    );
    expect((limited as RateLimited).retryAfter, const Duration(seconds: 3));
    expect(limited.detail, isNot(contains(testKey)));
  });

  test('modèles : seuls ceux qui conversent, sans doublon daté', () async {
    final models = await answering(
      '''
{"data":[
 {"id":"gpt-4o","created":10},{"id":"gpt-4o-2024-08-06","created":11},
 {"id":"gpt-6.2-sol","created":50},{"id":"gpt-4o-audio-preview","created":12},
 {"id":"text-embedding-3-large","created":9},{"id":"dall-e-3","created":8},
 {"id":"gpt-9-nova","created":60},{"id":"whisper-1","created":1}]}''',
    ).listModels();
    final list = (models as Ok<List<LlmModel>>).value;
    expect(list.map((m) => m.id), ['gpt-9-nova', 'gpt-6.2-sol', 'gpt-4o']);
    expect(list[1].name, 'GPT-6.2 Sol');
    expect(list[1].contextWindow, 1050000);
  });

  test('clé absente du coffre : aucun envoi', () async {
    final provider = OpenAiProvider(
      readKey: () async => const Ok(null),
      client: MockClient((_) async => throw StateError('envoyé')),
    );
    expect((await run(provider)).single, isA<LlmFailed>());
    expect((await provider.listModels() as Err).failure, isA<AiKeyInvalid>());
  });
}
