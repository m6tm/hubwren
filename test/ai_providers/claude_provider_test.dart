import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/data/claude_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

/// Un flux SSE au format de l'API. Les réponses sont simulées : aucun de ces
/// tests n'appelle Claude.
String sse(List<Map<String, Object?>> events) =>
    events.map((e) => 'event: ${e['type']}\ndata: ${jsonEncode(e)}\n\n').join();

Map<String, Object?> start(int index, Map<String, Object?> block) => {
  'type': 'content_block_start',
  'index': index,
  'content_block': block,
};
Map<String, Object?> delta(int index, Map<String, Object?> delta) => {
  'type': 'content_block_delta',
  'index': index,
  'delta': delta,
};
Map<String, Object?> json(int index, String part) =>
    delta(index, {'type': 'input_json_delta', 'partial_json': part});
Map<String, Object?> text(int index, String value) =>
    delta(index, {'type': 'text_delta', 'text': value});
List<Map<String, Object?>> end(String reason) => [
  {
    'type': 'message_delta',
    'delta': {'stop_reason': reason},
    'usage': {'output_tokens': 12},
  },
  {'type': 'message_stop'},
];
const messageStart = {
  'type': 'message_start',
  'message': {
    'usage': {'input_tokens': 5, 'cache_read_input_tokens': 20},
  },
};

void main() {
  const hello = LlmRequest(
    model: 'claude-opus-5-6',
    messages: [LlmUserMessage('Bonjour')],
  );

  Future<(List<LlmEvent>, http.BaseRequest, Map<String, Object?>)> run(
    Stream<List<int>> body, {
    int status = 200,
    Map<String, String> headers = const {},
    LlmRequest request = hello,
    Duration idleTimeout = const Duration(seconds: 5),
  }) async {
    late http.BaseRequest sent;
    late Map<String, Object?> sentBody;
    final provider = ClaudeProvider(
      readKey: () async => const Ok(Secret('sk-test')),
      idleTimeout: idleTimeout,
      client: MockClient.streaming((request, bodyStream) async {
        sent = request;
        sentBody = jsonDecode(
          await bodyStream.bytesToString(),
        ) as Map<String, Object?>;
        return http.StreamedResponse(body, status, headers: headers);
      }),
    );
    return (await provider.send(request).toList(), sent, sentBody);
  }

  /// Découpe en petits morceaux, y compris au milieu des accents.
  Stream<List<int>> chunks(String body, [int size = 7]) async* {
    final bytes = utf8.encode(body);
    for (var i = 0; i < bytes.length; i += size) {
      yield bytes.sublist(i, (i + size).clamp(0, bytes.length));
    }
  }

  test('texte en streaming, malgré un découpage arbitraire', () async {
    final (events, sent, body) = await run(
      chunks(
        sse([
          messageStart,
          {'type': 'ping'},
          start(0, {'type': 'text', 'text': ''}),
          text(0, 'Bonjour à '),
          text(0, 'tous 👋'),
          {'type': 'content_block_stop', 'index': 0},
          {'type': 'evenement_futur'},
          ...end('end_turn'),
        ]),
      ),
    );
    expect(events.whereType<LlmTextDelta>().map((e) => e.text), [
      'Bonjour à ',
      'tous 👋',
    ]);
    final done = events.last as LlmDone;
    expect(done.stop, LlmStop.endTurn);
    expect(done.message.text, 'Bonjour à tous 👋');
    expect((done.inputTokens, done.outputTokens), (25, 12));

    expect(sent.url.host, 'api.anthropic.com');
    expect(sent.headers['x-api-key'], 'sk-test');
    expect(sent.headers['anthropic-version'], '2026-10-21');
    expect(body['stream'], true);
    expect(body, isNot(contains('tools')));
    expect(jsonEncode(body), isNot(contains('sk-test')));
  });

  test('plusieurs appels d’outils, puis renvoi exact du contenu', () async {
    final (events, _, _) = await run(
      chunks(
        sse([
          messageStart,
          start(0, {'type': 'thinking', 'thinking': '', 'signature': ''}),
          delta(0, {'type': 'signature_delta', 'signature': 'sig=='}),
          start(1, {'type': 'text', 'text': ''}),
          text(1, 'Je regarde.'),
          start(2, {
            'type': 'tool_use',
            'id': 'a',
            'name': 'echo',
            'input': {},
          }),
          json(2, '{"text": "é'),
          json(2, 'té"}'),
          start(3, {
            'type': 'tool_use',
            'id': 'b',
            'name': 'get_time',
            'input': {},
          }),
          start(4, {
            'type': 'tool_use',
            'id': 'c',
            'name': 'echo',
            'input': {},
          }),
          json(4, '{"text": "coupé'),
          ...end('tool_use'),
        ]),
      ),
      request: const LlmRequest(
        model: 'claude-opus-5-6',
        messages: [LlmUserMessage('Bonjour')],
        tools: [
          LlmTool(
            name: 'echo',
            description: 'Répète',
            inputSchema: {'type': 'object'},
          ),
        ],
      ),
    );
    final done = events.last as LlmDone;
    final [echo, time, broken] = done.message.toolCalls;
    expect(done.stop, LlmStop.toolUse);
    expect(echo.id, 'a');
    expect(echo.arguments, {'text': 'été'});
    expect(time.arguments, isEmpty);
    expect(broken.arguments, isNull);

    final (_, _, body) = await run(
      const Stream.empty(),
      request: LlmRequest(
        model: 'claude-opus-5-6',
        messages: [
          const LlmUserMessage('Bonjour'),
          done.message,
          const LlmToolResultsMessage([
            LlmToolResult(callId: 'a', content: 'été'),
            LlmToolResult(callId: 'b', content: '12 h'),
            LlmToolResult(callId: 'c', content: 'non', isError: true),
          ]),
        ],
      ),
    );
    expect(body['messages'], [
      {'role': 'user', 'content': 'Bonjour'},
      {
        'role': 'assistant',
        'content': [
          {'type': 'thinking', 'thinking': '', 'signature': 'sig=='},
          {'type': 'text', 'text': 'Je regarde.'},
          {
            'type': 'tool_use',
            'id': 'a',
            'name': 'echo',
            'input': {'text': 'été'},
          },
          {
            'type': 'tool_use',
            'id': 'b',
            'name': 'get_time',
            'input': <String, Object?>{},
          },
          {
            'type': 'tool_use',
            'id': 'c',
            'name': 'echo',
            'input': {'INVALID_JSON': '{"text": "coupé'},
          },
        ],
      },
      {
        'role': 'user',
        'content': [
          {'type': 'tool_result', 'tool_use_id': 'a', 'content': 'été'},
          {'type': 'tool_result', 'tool_use_id': 'b', 'content': '12 h'},
          {
            'type': 'tool_result',
            'tool_use_id': 'c',
            'content': 'non',
            'is_error': true,
          },
        ],
      },
    ]);
  });

  for (final reason in ['max_tokens', 'refusal', 'schema_enforcement_failed']) {
    test('arrêt « $reason » : aucun appel exécutable', () async {
      final (events, _, _) = await run(
        chunks(
          sse([
            messageStart,
            start(0, {'type': 'tool_use', 'id': 'a', 'name': 'x', 'input': {}}),
            json(0, '{}'),
            ...end(reason),
          ]),
        ),
      );
      expect((events.last as LlmDone).message.toolCalls, isEmpty);
    });
  }

  test('relais vers un autre modèle : l’appel interrompu est écarté', () async {
    final (events, _, _) = await run(
      chunks(
        sse([
          messageStart,
          start(0, {'type': 'thinking', 'thinking': '', 'signature': 's'}),
          start(1, {'type': 'text', 'text': 'Début. '}),
          start(2, {'type': 'tool_use', 'id': 'a', 'name': 'x', 'input': {}}),
          start(3, {'type': 'fallback'}),
          start(4, {'type': 'tool_use', 'id': 'b', 'name': 'y', 'input': {}}),
          ...end('tool_use'),
        ]),
      ),
    );
    final message = (events.last as LlmDone).message;
    expect(message.toolCalls.single.id, 'b');
    expect(message.native!.blocks.map((b) => b['type']), [
      'text',
      'fallback',
      'tool_use',
    ]);
  });

  test('réflexion liée au contexte : écartée plutôt que refusée', () async {
    Future<Map<String, Object?>> bodyFor(String model) async {
      final (_, _, body) = await run(
        const Stream.empty(),
        request: LlmRequest(
          model: model,
          messages: const [LlmUserMessage('a')],
        ),
      );
      return body;
    }

    for (final model in ['claude-opus-5-6', 'claude-fable-5-1']) {
      final body = await bodyFor(model);
      expect(body['thinking'], {
        'type': 'adaptive',
        'block_binding': {'prefix_mismatch_behavior': 'drop_block'},
      });
      expect(body['fallbacks'], 'default');
    }
    expect(await bodyFor('claude-haiku-5-5'), contains('thinking'));
    expect(await bodyFor('claude-haiku-5-5'), isNot(contains('fallbacks')));
    // Ces réglages seraient refusés par les modèles plus anciens.
    for (final model in ['claude-haiku-4-5', 'claude-haiku-4-5-20251001']) {
      expect(await bodyFor(model), isNot(contains('thinking')));
    }
  });

  test('changement de modèle : le contenu d’origine est réécrit', () async {
    final (_, _, body) = await run(
      const Stream.empty(),
      request: LlmRequest(
        model: 'claude-sonnet-5-6',
        messages: [
          const LlmUserMessage('a'),
          LlmAssistantMessage(
            text: 'Je note.',
            toolCalls: [
              LlmToolCall.of(id: 'c', name: 'x', arguments: const {'n': 1}),
            ],
            native: const LlmNativeContent('claude/claude-opus-5-6', [
              {'type': 'thinking', 'thinking': '', 'signature': 's'},
            ]),
          ),
          const LlmToolResultsMessage([
            LlmToolResult(callId: 'c', content: 'ok'),
          ]),
        ],
      ),
    );
    expect((body['messages']! as List<Object?>)[1], {
      'role': 'assistant',
      'content': [
        {'type': 'text', 'text': 'Je note.'},
        {
          'type': 'tool_use',
          'id': 'c',
          'name': 'x',
          'input': {'n': 1},
        },
      ],
    });
  });

  group('échecs typés', () {
    Future<AppFailure> fail(
      Stream<List<int>> body, {
      int status = 200,
      Map<String, String> headers = const {},
      Duration idleTimeout = const Duration(seconds: 5),
    }) async {
      final (events, _, _) = await run(
        body,
        status: status,
        headers: headers,
        idleTimeout: idleTimeout,
      );
      return (events.last as LlmFailed).failure;
    }

    Stream<List<int>> error(String type) => chunks(
      jsonEncode({
        'type': 'error',
        'error': {'type': type, 'message': 'détail'},
      }),
    );

    test('401', () async {
      final failure = await fail(error('authentication_error'), status: 401);
      expect(failure, isA<AiKeyInvalid>());
      expect(failure.detail, 'détail');
    });

    test('429 avec délai conseillé', () async {
      final failure = await fail(
        error('rate_limit_error'),
        status: 429,
        headers: {'retry-after': '30'},
      );
      expect((failure as RateLimited).retryAfter, const Duration(seconds: 30));
    });

    test('529, 400 et page HTML d’un relais', () async {
      expect(
        await fail(error('overloaded_error'), status: 529),
        isA<ServiceUnavailable>(),
      );
      expect(
        await fail(error('invalid_request_error'), status: 400),
        isA<AiRequestInvalid>(),
      );
      expect(
        await fail(chunks('<html>'), status: 502),
        isA<ServiceUnavailable>(),
      );
    });

    test('erreur en cours de flux', () async {
      final failure = await fail(
        chunks(
          sse([
            messageStart,
            {
              'type': 'error',
              'error': {'type': 'rate_limit_error', 'message': 'x'},
            },
          ]),
        ),
      );
      expect(failure, isA<RateLimited>());
    });

    test('réseau : flux tronqué, connexion rompue, silence', () async {
      final partial = sse([
        messageStart,
        start(0, {'type': 'text', 'text': ''}),
      ]);
      expect(await fail(chunks(partial)), isA<ConnectionLost>());
      expect(
        await fail(() async* {
          yield* chunks(partial);
          throw http.ClientException('Connection reset');
        }()),
        isA<ConnectionLost>(),
      );
      expect(
        await fail(() async* {
          yield* chunks(partial);
          await Future<void>.delayed(const Duration(seconds: 1));
        }(), idleTimeout: const Duration(milliseconds: 100)),
        isA<RequestTimeout>(),
      );
    });
  });
}
