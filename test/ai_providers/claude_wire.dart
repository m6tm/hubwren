import 'package:http/http.dart' as http;
import 'package:hubwren/features/ai_providers/data/claude_provider.dart';
import 'package:hubwren/features/ai_providers/data/http_llm_provider.dart'
    show ReadApiKey;
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

import '../support/llm_provider_contract.dart';

class ClaudeWire implements Wire {
  @override
  LlmProvider create(ReadApiKey readKey, http.Client client) =>
      ClaudeProvider(readKey: readKey, client: client);

  @override
  List<Json> events(Reply reply) {
    var index = 0;
    List<Json> block(Json start, List<Json> deltas) {
      final i = index++;
      return [
        {'type': 'content_block_start', 'index': i, 'content_block': start},
        for (final delta in deltas)
          {'type': 'content_block_delta', 'index': i, 'delta': delta},
        {'type': 'content_block_stop', 'index': i},
      ];
    }

    return [
      {
        'type': 'message_start',
        'message': {
          'usage': {'input_tokens': 5, 'cache_read_input_tokens': 20},
        },
      },
      {'type': 'ping'},
      if (reply.text.isNotEmpty)
        ...block(
          {'type': 'text', 'text': ''},
          [
            for (final text in reply.text) {'type': 'text_delta', 'text': text},
          ],
        ),
      for (final call in reply.calls)
        ...block(
          {'type': 'tool_use', 'id': call.id, 'name': call.name, 'input': {}},
          [
            for (final part in call.parts)
              {'type': 'input_json_delta', 'partial_json': part},
          ],
        ),
      if (!reply.cut) ...[
        {
          'type': 'message_delta',
          'delta': {
            'stop_reason': reply.calls.isEmpty ? 'end_turn' : 'tool_use',
          },
          'usage': {'output_tokens': 12},
        },
        {'type': 'message_stop'},
      ],
    ];
  }

  @override
  (int, Json) error(Failing reason) {
    final (status, type, message) = switch (reason) {
      Failing.badKey => (401, 'authentication_error', 'invalid x-api-key'),
      Failing.noCredit => (402, 'billing_error', 'credit'),
      Failing.tooManyRequests => (429, 'rate_limit_error', 'slow'),
      Failing.down => (529, 'overloaded_error', 'Overloaded'),
      Failing.tooLong => (
        400,
        'invalid_request_error',
        'prompt is too long: 210000 tokens > 200000 maximum',
      ),
      Failing.noModel => (404, 'not_found_error', 'model: x'),
    };
    return (
      status,
      {
        'type': 'error',
        'error': {'type': type, 'message': message},
      },
    );
  }
}
