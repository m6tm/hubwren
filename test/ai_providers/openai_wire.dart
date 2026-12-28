import 'package:http/http.dart' as http;
import 'package:hubwren/features/ai_providers/data/http_llm_provider.dart'
    show ReadApiKey;
import 'package:hubwren/features/ai_providers/data/openai_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

import '../support/llm_provider_contract.dart';

class OpenAiWire implements Wire {
  @override
  LlmProvider create(ReadApiKey readKey, http.Client client) =>
      OpenAiProvider(readKey: readKey, client: client);

  @override
  List<Json> events(Reply reply) {
    var index = 0;
    final events = <Json>[
      {'type': 'response.created', 'response': <String, Object?>{}},
      {
        'type': 'response.output_item.done',
        'output_index': index++,
        'item': {'type': 'reasoning', 'id': 'rs', 'encrypted_content': 'x'},
      },
    ];
    void item(Json start, String deltaType, List<String> deltas, Json end) {
      final i = index++;
      events.addAll([
        {
          'type': 'response.output_item.added',
          'output_index': i,
          'item': start,
        },
        for (final delta in deltas)
          {'type': deltaType, 'output_index': i, 'delta': delta},
        {'type': 'response.output_item.done', 'output_index': i, 'item': end},
      ]);
    }

    if (reply.text.isNotEmpty) {
      item(
        {'type': 'message', 'role': 'assistant', 'content': <Object?>[]},
        'response.output_text.delta',
        reply.text,
        {
          'type': 'message',
          'role': 'assistant',
          'content': [
            {'type': 'output_text', 'text': reply.text.join()},
          ],
        },
      );
    }
    for (final call in reply.calls) {
      final start = {
        'type': 'function_call',
        'id': 'fc_${call.id}',
        'call_id': call.id,
        'name': call.name,
        'arguments': '',
      };
      item(start, 'response.function_call_arguments.delta', call.parts, {
        ...start,
        'arguments': call.parts.join(),
      });
    }
    if (!reply.cut) {
      events.add({
        'type': 'response.completed',
        'response': {
          'status': 'completed',
          'usage': {'input_tokens': 25, 'output_tokens': 12},
        },
      });
    }
    return events;
  }

  @override
  (int, Json) error(Failing reason) {
    final (status, type, code) = switch (reason) {
      Failing.badKey => (401, 'invalid_request_error', 'invalid_api_key'),
      Failing.noCredit => (429, 'insufficient_quota', 'insufficient_quota'),
      Failing.tooManyRequests => (429, 'requests', 'rate_limit_exceeded'),
      Failing.down => (503, 'server_error', null),
      Failing.tooLong => (
        400,
        'invalid_request_error',
        'context_length_exceeded',
      ),
      Failing.noModel => (404, 'invalid_request_error', 'model_not_found'),
    };
    return (
      status,
      {
        'error': {'type': type, 'code': code, 'message': 'détail'},
      },
    );
  }
}
