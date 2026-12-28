import 'http_llm_provider.dart';
import 'tool_schema.dart';
import '../../../core/errors/result.dart';
import '../domain/llm_model.dart';
import '../domain/llm_provider.dart';

/// Adaptateur Claude : API Messages en HTTP direct, réponse en streaming.
class ClaudeProvider extends HttpLlmProvider {
  ClaudeProvider({
    required super.readKey,
    required super.client,
    // L'API envoie des `ping` pendant que le modèle réfléchit.
    super.idleTimeout = const Duration(seconds: 90),
  }) : super(host: _host);

  static const _host = 'api.anthropic.com';
  static const _maxTokens = 64000;

  /// Familles et versions qui rattachent leur réflexion à la conversation.
  static final _version = RegExp(
    r'^claude-(fable|mythos|opus|sonnet|haiku)-(\d+)(?:-(\d{1,2}))?(?:-|$)',
  );

  static bool _bindsThinking(String model) {
    final match = _version.firstMatch(model);
    if (match == null) return false;
    final version = int.parse(match[2]!) * 100 + int.parse(match[3] ?? '0');
    return version >=
        (const {'fable', 'mythos'}.contains(match[1]) ? 501 : 505);
  }

  @override
  Uri sendUrl(LlmRequest request) => Uri.https(_host, '/v1/messages');

  @override
  Map<String, String> headers(String key) => {
    'x-api-key': key,
    'anthropic-version': '2026-10-21',
    'anthropic-beta':
        'server-side-fallback-2026-07-01,thinking-binding-controls-2026-08-01',
  };

  @override
  LlmReply startReply(LlmRequest request) => _Reply(request.model);

  @override
  Json body(LlmRequest request) => {
    'model': request.model,
    'max_tokens': request.maxOutputTokens ?? _maxTokens,
    'stream': true,
    if (_bindsThinking(request.model)) ...{
      // Un ancien message retiré ou un serveur MCP déconnecté change ce qui
      // précède une réflexion. L'API l'écarte alors, au lieu de tout refuser.
      'thinking': {
        'type': 'adaptive',
        'block_binding': {'prefix_mismatch_behavior': 'drop_block'},
      },
      'output_config': {'effort': 'medium'},
      // Si un filtre de sécurité refuse à tort, l'API relance elle-même la
      // demande sur un autre modèle Claude. Haiku ne le permet pas.
      if (!request.model.startsWith('claude-haiku')) 'fallbacks': 'default',
    },
    'cache_control': {'type': 'ephemeral'},
    'system': ?request.system,
    if (request.tools.isNotEmpty)
      'tools': [
        for (final tool in request.tools)
          {
            'name': tool.name,
            'description': tool.description,
            'input_schema': objectRootSchema(tool.inputSchema),
            'eager_input_streaming': true,
          },
      ],
    'messages': [
      for (final message in request.messages) _message(message, request.model),
    ],
  };

  static Json _message(LlmMessage message, String model) => switch (message) {
    LlmUserMessage(:final text) => {'role': 'user', 'content': text},
    LlmAssistantMessage(:final native?) when native.source == _source(model) =>
      {'role': 'assistant', 'content': native.blocks},
    LlmAssistantMessage(:final text, :final toolCalls) => {
      'role': 'assistant',
      'content': [
        if (text.isNotEmpty) {'type': 'text', 'text': text},
        for (final call in toolCalls)
          {
            'type': 'tool_use',
            'id': call.id,
            'name': call.name,
            'input': call.arguments ?? {'INVALID_JSON': call.rawArguments},
          },
      ],
    },
    LlmToolResultsMessage(:final results) => {
      'role': 'user',
      'content': [
        for (final result in results)
          {
            'type': 'tool_result',
            'tool_use_id': result.callId,
            'content': result.content,
            if (result.isError) 'is_error': true,
          },
      ],
    },
  };

  static String _source(String model) => 'claude/$model';

  @override
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel}) {
    Uri page([String? after]) =>
        Uri.https(_host, '/v1/models', {'limit': '1000', 'after_id': ?after});
    return readModelPages(
      page(),
      (url) => getJson(url, cancel: cancel),
      next: (json) =>
          json['has_more'] == true ? page(json['last_id']! as String) : null,
      models: (json) => [
        for (final model in (json['data']! as List<Object?>).cast<Json>())
          if (model['lifecycle'] != 'retired')
            LlmModel(
              id: model['id']! as String,
              name: model['display_name'] as String?,
              contextWindow: model['max_input_tokens'] as int?,
              maxOutputTokens: model['max_tokens'] as int?,
              supportsTools: true,
            ),
      ],
    );
  }

  @override
  AppFailure httpFailure(ErrorResponse response) {
    final message = response.message;
    return switch (response.status) {
      401 || 403 => AiKeyInvalid(message),
      402 => AiQuotaExceeded(message),
      413 => AiContextTooLong(message),
      429 => RateLimited(retryAfter: response.retryAfter, detail: message),
      >= 500 => ServiceUnavailable(message),
      _ => _failure('${response.error['type']}', message),
    };
  }

  /// Une erreur peut aussi arriver en cours de flux, après un code 200.
  static AppFailure _failure(String type, String? message) => switch (type) {
    'authentication_error' || 'permission_error' => AiKeyInvalid(message),
    'billing_error' => AiQuotaExceeded(message),
    'rate_limit_error' => RateLimited(detail: message),
    'not_found_error' => AiModelUnknown(message),
    // L'API n'a pas de code propre au contexte trop long, seulement ce texte.
    'invalid_request_error'
        when (message ?? '').contains('prompt is too long') =>
      AiContextTooLong(message),
    'invalid_request_error' => AiRequestInvalid(message),
    _ => ServiceUnavailable(message),
  };
}

/// Reconstitue la réponse à partir des événements du flux.
class _Reply implements LlmReply {
  _Reply(this._model);

  final String _model;

  /// Par index : les blocs tels que l'API les a commencés, puis complétés.
  final Map<int, Map<String, Object?>> _blocks = {};
  final Map<int, StringBuffer> _toolInputs = {};
  String? _stopReason;
  int _inputTokens = 0;
  int _outputTokens = 0;

  LlmUsage get _usage =>
      LlmUsage(inputTokens: _inputTokens, outputTokens: _outputTokens);

  @override
  LlmEvent end() => const LlmFailed(ConnectionLost('Réponse interrompue'));

  @override
  Iterable<LlmEvent> apply(Json event) {
    switch (event) {
      case {'type': 'error'}:
        final error = event['error'];
        final (type, message) = error is Json
            ? ('${error['type']}', error['message'] as String?)
            : ('', null);
        return [LlmFailed(ClaudeProvider._failure(type, message))];
      case {
        'type': 'message_start',
        'message': {'usage': final Map<String, Object?> usage},
      }:
        _readUsage(usage);
        return [_usage];
      case {
        'type': 'content_block_start',
        'index': final int index,
        'content_block': final Map<String, Object?> block,
      }:
        _blocks[index] = {...block};
        if (block['type'] == 'tool_use') {
          _toolInputs[index] = StringBuffer();
          return [
            LlmToolCallStarted(
              block['id']! as String,
              block['name']! as String,
            ),
          ];
        }
      case {
        'type': 'content_block_delta',
        'index': final int index,
        'delta': final Map<String, Object?> delta,
      }:
        return [?_applyDelta(index, delta)];
      case {'type': 'content_block_stop', 'index': final int index}:
        if (_toolInputs[index] case final input?) {
          return [LlmToolCallComplete(_toolCall(_blocks[index]!, '$input'))];
        }
      case {'type': 'message_delta'}:
        if (event['delta'] case {'stop_reason': final String reason}) {
          _stopReason = reason;
        }
        if (event['usage'] case final Map<String, Object?> usage) {
          _readUsage(usage);
          return [_usage];
        }
      case {'type': 'message_stop'}:
        return [_finish()];
    }
    return const [];
  }

  LlmEvent? _applyDelta(int index, Map<String, Object?> delta) {
    final block = _blocks[index];
    if (block == null) return null;
    void append(String field, Object? value) =>
        block[field] = '${block[field] ?? ''}$value';
    switch (delta['type']) {
      case 'text_delta':
        append('text', delta['text']);
        return LlmTextDelta(delta['text'] as String);
      case 'input_json_delta':
        final part = '${delta['partial_json']}';
        _toolInputs[index]?.write(part);
        if (block['id'] case final String id when part.isNotEmpty) {
          return LlmToolCallArgumentsDelta(id, part);
        }
      case 'thinking_delta':
        append('thinking', delta['thinking']);
      case 'signature_delta':
        block['signature'] = delta['signature'];
    }
    return null;
  }

  void _readUsage(Map<String, Object?> usage) {
    int read(String field) => (usage[field] as int?) ?? 0;
    final input =
        read('input_tokens') +
        read('cache_creation_input_tokens') +
        read('cache_read_input_tokens');
    if (input > 0) _inputTokens = input;
    if (usage['output_tokens'] case final int output) _outputTokens = output;
  }

  LlmDone _finish() {
    final stop = switch (_stopReason) {
      'end_turn' || 'stop_sequence' => LlmStop.endTurn,
      'tool_use' => LlmStop.toolUse,
      'max_tokens' || 'model_context_window_exceeded' => LlmStop.maxTokens,
      'refusal' => LlmStop.refusal,
      _ => LlmStop.other,
    };
    final indexes = _blocks.keys.toList()..sort();
    final lastFallback = indexes.lastIndexWhere(
      (index) => _blocks[index]!['type'] == 'fallback',
    );

    final text = StringBuffer();
    final calls = <LlmToolCall>[];
    final native = <Map<String, Object?>>[];
    for (final (position, index) in indexes.indexed) {
      final block = _blocks[index]!;
      final type = block['type'];
      // Avant le relais vers un autre modèle, seul le texte reste valable.
      if (position < lastFallback && type != 'text' && type != 'fallback') {
        continue;
      }
      if (type == 'text') {
        // L'API refuse un bloc de texte vide.
        if ('${block['text']}'.isEmpty) continue;
        text.write(block['text']);
      }
      if (type == 'tool_use') {
        // Hors `tool_use`, un appel peut être tronqué : on ne le garde pas.
        if (stop != LlmStop.toolUse) continue;
        final call = _toolCall(block, _toolInputs[index].toString());
        calls.add(call);
        block['input'] = call.arguments ?? {'INVALID_JSON': call.rawArguments};
      }
      native.add(block);
    }
    return LlmDone(
      stop: stop,
      message: LlmAssistantMessage(
        text: text.toString(),
        toolCalls: calls,
        native: LlmNativeContent(ClaudeProvider._source(_model), native),
      ),
      inputTokens: _inputTokens,
      outputTokens: _outputTokens,
    );
  }

  static LlmToolCall _toolCall(Map<String, Object?> block, String streamed) {
    // Un outil sans paramètre peut n'envoyer aucun fragment.
    final raw = streamed.isEmpty ? '{}' : streamed;
    return LlmToolCall(
      id: block['id'] as String,
      name: block['name'] as String,
      arguments: decodeArguments(raw),
      rawArguments: raw,
    );
  }
}
