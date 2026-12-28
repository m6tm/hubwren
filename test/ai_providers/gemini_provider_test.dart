import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/data/gemini_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

import '../support/llm_provider_contract.dart';
import 'gemini_wire.dart';

void main() {
  GeminiProvider answering(
    http.Response Function(http.Request request) reply,
  ) => GeminiProvider(
    readKey: () async => const Ok(Secret(testKey)),
    client: MockClient((request) async => reply(request)),
  );
  Future<LlmEvent> last(String body, {int status = 200}) =>
      answering((_) => http.Response(body, status))
          .send(ask(const [LlmUserMessage('a')]))
          .last;

  test('demande : clé en en-tête, signature et résultats groupés', () async {
    final harness = HttpHarness(GeminiWire());
    final provider = harness.build(const [
      Reply(
        calls: [
          (id: '', name: 'notes__add', parts: ['{"text":"1"}']),
          (id: '', name: 'notes__add', parts: ['{"text":"2"}']),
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
      LlmToolResultsMessage([
        for (final (index, call) in first.message.toolCalls.indexed)
          LlmToolResult(
            callId: call.id,
            content: 'r$index',
            isError: index == 1,
          ),
      ]),
    ];
    await provider.send(ask(next)).drain<void>();
    await provider.send(ask(next, model: 'gemini-autre')).drain<void>();

    final request = harness.requests.first;
    expect(request.headers['x-goog-api-key'], testKey);
    expect('${request.url}', isNot(contains(testKey)));
    expect(request.url.path, endsWith('/modele:streamGenerateContent'));

    final [_, same, other] = harness.bodies;
    expect((same['contents']! as List<Object?>).skip(1), [
      {
        'role': 'model',
        'parts': [
          {
            'functionCall': {
              'name': 'notes__add',
              'args': {'text': '1'},
            },
            'thoughtSignature': 'sig',
          },
          {
            'functionCall': {
              'name': 'notes__add',
              'args': {'text': '2'},
            },
          },
        ],
      },
      {
        'role': 'user',
        'parts': [
          {
            'functionResponse': {
              'name': 'notes__add',
              'response': {'output': 'r0'},
            },
          },
          {
            'functionResponse': {
              'name': 'notes__add',
              'response': {'error': 'r1'},
            },
          },
        ],
      },
    ]);
    // Ailleurs, l'appel porte notre identifiant et la signature de secours.
    final parts =
        ((other['contents']! as List<Object?>)[1]! as Json)['parts']!
            as List<Object?>;
    expect((parts.first! as Json)['thoughtSignature'], isNotNull);
    expect((parts.last! as Json)['thoughtSignature'], isNull);
    expect(jsonEncode(other), contains(first.message.toolCalls.first.id));
  });

  test('blocages : une réponse vide n’est jamais un succès muet', () async {
    final blocked = await last(
      sse([
        {
          'promptFeedback': {'blockReason': 'SAFETY'},
        },
      ]),
    );
    expect((blocked as LlmDone).stop, LlmStop.refusal);
    for (final (reason, stop) in [
      ('SAFETY', LlmStop.refusal),
      ('MAX_TOKENS', LlmStop.maxTokens),
      ('INCONNU', LlmStop.other),
    ]) {
      final event = await last(
        sse([
          {
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'functionCall': {
                        'name': 'x',
                        'args': <String, Object?>{},
                      },
                    },
                  ],
                },
                'finishReason': reason,
              },
            ],
          },
        ]),
      );
      expect((event as LlmDone).stop, stop);
      expect(event.message.toolCalls, isEmpty);
    }
    final malformed = await last(
      sse([
        {
          'candidates': [
            {'finishReason': 'MALFORMED_FUNCTION_CALL'},
          ],
        },
      ]),
    );
    expect(malformed, isA<LlmFailed>());
  });

  test('429 : délai lu, quota du jour distingué', () async {
    Future<AppFailure> failure(List<Json> details) async => (await last(
      jsonEncode({
        'error': {'code': 429, 'message': 'x', 'details': details},
      }),
      status: 429,
    ) as LlmFailed).failure;
    final wait = await failure([
      {'retryDelay': '1.5s'},
    ]);
    expect(
      (wait as RateLimited).retryAfter,
      const Duration(milliseconds: 1500),
    );
    expect(
      await failure([
        {
          'violations': [
            {'quotaId': 'GenerateRequestsPerDayPerProject'},
          ],
        },
      ]),
      isA<AiQuotaExceeded>(),
    );
  });

  test('modèles : toutes les pages, seuls ceux qui conversent', () async {
    final provider = answering((request) {
      final second = request.url.queryParameters['pageToken'] == 'suite';
      Json model(String id, [String method = 'generateContent']) => {
        'name': 'models/$id',
        'displayName': id.toUpperCase(),
        'inputTokenLimit': 1000,
        'supportedGenerationMethods': [method],
      };
      return http.Response(
        jsonEncode({
          'models': second
              ? [model('gemini-9-neon')]
              : [
                  model('gemini-3.8-flash'),
                  model('gemini-3.8-flash-image'),
                  model('gemini-embedding-1', 'embedContent'),
                ],
          if (!second) 'nextPageToken': 'suite',
        }),
        200,
      );
    });
    final list = (await provider.listModels() as Ok<List<LlmModel>>).value;
    expect(list.map((m) => (m.id, m.supportsTools)), [
      ('gemini-3.8-flash', true),
      ('gemini-9-neon', null),
    ]);
    expect(list.first.contextWindow, 1000);
  });
}
