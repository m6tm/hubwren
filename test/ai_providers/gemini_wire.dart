import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:hubwren/features/ai_providers/data/gemini_provider.dart';
import 'package:hubwren/features/ai_providers/data/http_llm_provider.dart'
    show ReadApiKey;
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

import '../support/llm_provider_contract.dart';

/// Gemini envoie chaque appel d'un bloc, sans identifiant.
class GeminiWire implements Wire {
  @override
  LlmProvider create(ReadApiKey readKey, http.Client client) =>
      GeminiProvider(readKey: readKey, client: client);

  static int _responses = 0;

  @override
  List<Json> events(Reply reply) {
    final responseId = 'r${_responses++}';
    Json part(Json part) => {
      'responseId': responseId,
      'candidates': [
        {
          'content': {
            'role': 'model',
            'parts': [part],
          },
        },
      ],
    };
    return [
      part({'text': 'Je réfléchis', 'thought': true}),
      for (final text in reply.text) part({'text': text}),
      for (final (index, call) in reply.calls.indexed)
        part({
          'functionCall': {
            'name': call.name,
            'args': jsonDecode(call.parts.join()),
          },
          if (index == 0) 'thoughtSignature': 'sig',
        }),
      if (!reply.cut)
        {
          'candidates': [
            {'finishReason': 'STOP'},
          ],
          'usageMetadata': {
            'promptTokenCount': 25,
            'candidatesTokenCount': 10,
            'thoughtsTokenCount': 2,
          },
        },
    ];
  }

  @override
  (int, Json) error(Failing reason) {
    final (status, message, details) = switch (reason) {
      Failing.badKey => (
        400,
        'API key not valid.',
        [
          {'reason': 'API_KEY_INVALID'},
        ],
      ),
      Failing.noCredit => (402, 'credit', const <Json>[]),
      Failing.tooManyRequests => (
        429,
        'quota',
        [
          {'retryDelay': '37s'},
        ],
      ),
      Failing.down => (503, 'overloaded', const <Json>[]),
      Failing.tooLong => (
        400,
        'The input token count (1200000) exceeds the maximum number of tokens',
        const <Json>[],
      ),
      Failing.noModel => (404, 'not found', const <Json>[]),
    };
    return (
      status,
      {
        'error': {'code': status, 'message': message, 'details': details},
      },
    );
  }
}
