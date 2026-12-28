import '../../../core/errors/result.dart';
import '../domain/llm_model.dart';
import '../domain/llm_provider.dart';
import 'http_llm_provider.dart';
import 'tool_schema.dart';

/// Adaptateur OpenAI : API Responses en HTTP direct. Rien n'est conservé chez
/// OpenAI (`store: false`), donc tout l'historique est renvoyé à chaque fois.
class OpenAiProvider extends HttpLlmProvider {
  OpenAiProvider({
    required super.readKey,
    required super.client,
    // Un modèle peut réfléchir plusieurs minutes sans rien envoyer.
    super.idleTimeout = const Duration(minutes: 4),
  }) : super(host: _host);

  static const _host = 'api.openai.com';

  @override
  Uri sendUrl(LlmRequest request) => Uri.https(_host, '/v1/responses');

  @override
  Map<String, String> headers(String key) => {'authorization': 'Bearer $key'};

  @override
  LlmReply startReply(LlmRequest request) => _Reply(request.model);

  @override
  Json body(LlmRequest request) => {
    'model': request.model,
    'stream': true,
    'store': false,
    'instructions': ?request.system,
    'max_output_tokens': ?request.maxOutputTokens,
    if (request.tools.isNotEmpty)
      'tools': [
        for (final tool in request.tools)
          {
            'type': 'function',
            'name': tool.name,
            'description': tool.description,
            'parameters': objectRootSchema(tool.inputSchema),
            // Le mode strict refuse la plupart des schémas MCP.
            'strict': false,
          },
      ],
    'input': [
      for (final message in request.messages) ..._items(message, request.model),
    ],
  };

  static List<Json> _items(LlmMessage message, String model) =>
      switch (message) {
        LlmUserMessage(:final text) => [
          {'role': 'user', 'content': text},
        ],
        LlmAssistantMessage(:final native?)
            when native.source == _source(model) =>
          native.blocks,
        LlmAssistantMessage(:final text, :final toolCalls) => [
          if (text.isNotEmpty) {'role': 'assistant', 'content': text},
          for (final call in toolCalls)
            {
              'type': 'function_call',
              'call_id': call.id,
              'name': call.name,
              'arguments': call.rawArguments,
            },
        ],
        LlmToolResultsMessage(:final results) => [
          for (final result in results)
            {
              'type': 'function_call_output',
              'call_id': result.callId,
              // L'API n'a pas de champ pour signaler un échec.
              'output': result.isError
                  ? 'Erreur : ${result.content}'
                  : result.content,
            },
        ],
      };

  static String _source(String model) => 'openai/$model';

  /// L'API ne dit ni ce que fait un modèle, ni sa taille : on écarte par leur
  /// nom ceux qui ne conversent pas.
  static final _chat = RegExp(r'^(?:gpt-|o\d|chat-)');
  static final _other = RegExp(
    'audio|realtime|image|transcribe|tts|search|instruct|embedding|moderation|'
    'live|translate|codex|research|computer|gpt-3',
  );
  static final _dated = RegExp(r'-\d{4}-\d{2}-\d{2}$');
  static final _knownForTools = RegExp(r'^gpt-(?:4o|4\.1|[5-9])(?!.*chat)');

  @override
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel}) =>
      readModelPages(
        Uri.https(_host, '/v1/models'),
        (url) => getJson(url, cancel: cancel),
        next: (_) => null,
        models: (json) {
          final all = (json['data']! as List<Object?>).cast<Json>().toList()
            ..sort(
              (a, b) =>
                  ((b['created'] ?? 0) as int) - ((a['created'] ?? 0) as int),
            );
          final ids = {for (final model in all) model['id']! as String};
          return [
            for (final id in ids)
              if (id.startsWith(_chat) &&
                  !id.contains(_other) &&
                  // Une version datée fait doublon avec son nom court.
                  !ids.any((o) => o == id.replaceFirst(_dated, '') && o != id))
                _describe(id),
          ];
        },
      );

  static LlmModel _describe(String id) {
    final known = ModelCatalog(
      builtInModels.values.expand((list) => list).toList(),
      null,
    ).find(id);
    return known ??
        LlmModel(
          id: id,
          supportsTools: id.contains(_knownForTools) ? true : null,
        );
  }

  @override
  AppFailure httpFailure(ErrorResponse response) {
    final ErrorResponse(:error, :message) = response;
    if (_byCode('${error['code']}', message) ??
            _byCode('${error['type']}', message)
        case final failure? when failure is! RateLimited) {
      return failure;
    }
    return switch (response.status) {
      401 || 403 => AiKeyInvalid(message),
      404 => AiModelUnknown(message),
      429 => RateLimited(retryAfter: response.retryAfter, detail: message),
      >= 500 => ServiceUnavailable(message),
      _ => AiRequestInvalid(message),
    };
  }

  static AppFailure? _byCode(String code, String? message) => switch (code) {
    'model_not_found' => AiModelUnknown(message),
    'context_length_exceeded' => AiContextTooLong(message),
    'insufficient_quota' ||
    'credit_balance_exhausted' ||
    'organization_spend_limit_exceeded' ||
    'project_spend_limit_exceeded' ||
    'billing_not_active' => AiQuotaExceeded(message),
    'rate_limit_exceeded' ||
    'rate_limit_error' ||
    'slow_down' => RateLimited(detail: message),
    'server_error' ||
    'server_is_overloaded' ||
    'service_unavailable_error' => ServiceUnavailable(message),
    'invalid_api_key' => AiKeyInvalid(message),
    _ => null,
  };
}

class _Reply implements LlmReply {
  _Reply(this._model);

  final String _model;
  final _text = StringBuffer();

  /// Éléments terminés, par position dans la réponse.
  final Map<int, Json> _items = {};

  /// Identifiant d'appel de chaque élément en cours.
  final Map<int, String> _callIds = {};
  bool _refused = false;

  @override
  LlmEvent end() => const LlmFailed(ConnectionLost('Réponse interrompue'));

  @override
  Iterable<LlmEvent> apply(Json event) {
    final index = event['output_index'];
    switch (event['type']) {
      case 'response.output_text.delta':
        return [_write(event['delta']! as String)];
      case 'response.refusal.delta':
        _refused = true;
        return [_write(event['delta']! as String)];
      case 'response.output_item.added':
        if (event['item']
            case {
              'type': 'function_call',
              'call_id': final String id,
              'name': final String name,
            }
            when index is int) {
          _callIds[index] = id;
          return [LlmToolCallStarted(id, name)];
        }
      case 'response.function_call_arguments.delta':
        if (_callIds[index] case final id?) {
          return [LlmToolCallArgumentsDelta(id, event['delta']! as String)];
        }
      case 'response.output_item.done':
        final item = event['item']! as Json;
        _items[index! as int] = item;
        if (item['type'] == 'function_call') {
          return [LlmToolCallComplete(_call(item))];
        }
      case 'response.completed' || 'response.incomplete':
        return _finish(event['response']! as Json);
      case 'response.failed':
        final response = event['response'];
        return [
          LlmFailed(_failure(response is Json ? response['error'] : null)),
        ];
      case 'error':
        // Décrite à plat, ou dans un champ `error`.
        return [LlmFailed(_failure(event['error'] ?? event))];
    }
    return const [];
  }

  LlmTextDelta _write(String text) {
    _text.write(text);
    return LlmTextDelta(text);
  }

  static AppFailure _failure(Object? error) {
    final json = error is Json ? error : const <String, Object?>{};
    final message = switch (json['message']) {
      final String text => text,
      _ => null,
    };
    return OpenAiProvider._byCode('${json['code']}', message) ??
        OpenAiProvider._byCode('${json['type']}', message) ??
        (json['code'] is String
            ? AiRequestInvalid(message)
            : ServiceUnavailable(message));
  }

  Iterable<LlmEvent> _finish(Json response) {
    final complete = response['status'] == 'completed';
    final reason = switch (response['incomplete_details']) {
      {'reason': final Object reason} => reason,
      _ => null,
    };
    final ordered = [for (final i in _items.keys.toList()..sort()) _items[i]!];
    final calls = [
      if (complete)
        for (final item in ordered)
          if (item['type'] == 'function_call') _call(item),
    ];
    final usage = switch (response['usage']) {
      final Json usage => LlmUsage(
        inputTokens: (usage['input_tokens'] as int?) ?? 0,
        outputTokens: (usage['output_tokens'] as int?) ?? 0,
      ),
      _ => const LlmUsage(inputTokens: 0, outputTokens: 0),
    };
    return [
      usage,
      LlmDone(
        stop: switch (reason) {
          _ when _refused || reason == 'content_filter' => LlmStop.refusal,
          _ when calls.isNotEmpty => LlmStop.toolUse,
          _ when complete => LlmStop.endTurn,
          'max_output_tokens' => LlmStop.maxTokens,
          _ => LlmStop.other,
        },
        message: LlmAssistantMessage(
          text: '$_text',
          toolCalls: _refused ? const [] : calls,
          // Un contenu incomplet serait refusé au tour suivant.
          native: complete && !_refused && ordered.isNotEmpty
              ? LlmNativeContent(OpenAiProvider._source(_model), ordered)
              : null,
        ),
        inputTokens: usage.inputTokens,
        outputTokens: usage.outputTokens,
      ),
    ];
  }

  static LlmToolCall _call(Json item) {
    final raw = switch (item['arguments']) {
      final String text when text.isNotEmpty => text,
      _ => '{}',
    };
    return LlmToolCall(
      id: item['call_id']! as String,
      name: item['name']! as String,
      arguments: decodeArguments(raw),
      rawArguments: raw,
    );
  }
}
