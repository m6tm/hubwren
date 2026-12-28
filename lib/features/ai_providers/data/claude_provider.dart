import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/domain/secret.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/app_http_client.dart';
import '../../../core/network/network_exception.dart';
import '../domain/llm_provider.dart';

/// Adaptateur Claude : API Messages en HTTP direct, réponse en streaming.
class ClaudeProvider implements LlmProvider {
  ClaudeProvider({
    required this._apiKey,
    required http.Client client,
    this.model = 'claude-opus-5-6',
    this.effort = 'medium',
    this.maxTokens = 64000,
    this.idleTimeout = const Duration(seconds: 90),
  }) : _client = AppHttpClient(
         inner: client,
         allowedHosts: officialHosts,
         responseTimeout: idleTimeout,
       );

  static const providerId = 'claude';

  /// La clé ne part jamais ailleurs (SEC-5).
  static const officialHosts = {'api.anthropic.com'};
  static final _url = Uri.https('api.anthropic.com', '/v1/messages');

  final Secret _apiKey;
  final http.Client _client;
  final String model;
  final String effort;
  final int maxTokens;

  /// Silence au-delà duquel la connexion est jugée perdue. L'API envoie des
  /// `ping` pendant que le modèle réfléchit.
  final Duration idleTimeout;

  @override
  Stream<LlmEvent> send(LlmRequest request) async* {
    final httpRequest = http.Request('POST', _url)
      ..followRedirects = false
      ..headers.addAll({
        'content-type': 'application/json',
        'x-api-key': _apiKey.reveal(),
        'anthropic-version': '2026-10-21',
        'anthropic-beta': 'server-side-fallback-2026-07-01',
      })
      ..body = jsonEncode(_body(request));
    try {
      final response = await _client.send(httpRequest);
      if (response.statusCode != 200) {
        final body = await response.stream.bytesToString().timeout(idleTimeout);
        yield LlmFailed(_httpFailure(response, body));
        return;
      }
      final reply = _Reply();
      await for (final event in _sse(response.stream.timeout(idleTimeout))) {
        if (event['type'] == 'error') {
          yield LlmFailed(_streamFailure(event));
          return;
        }
        final update = reply.apply(event);
        if (update != null) yield update;
        if (update is LlmDone) return;
      }
      yield const LlmFailed(ConnectionLost('Réponse interrompue'));
    } on FormatException {
      yield const LlmFailed(ServiceUnavailable('Réponse illisible'));
    } catch (error) {
      yield LlmFailed(networkFailure(error) ?? UnknownFailure('$error'));
    }
  }

  Map<String, Object?> _body(LlmRequest request) => {
    'model': model,
    'max_tokens': maxTokens,
    'stream': true,
    'output_config': {'effort': effort},
    // Si un filtre de sécurité refuse à tort, l'API relance elle-même la
    // demande sur un autre modèle Claude.
    'fallbacks': 'default',
    'cache_control': {'type': 'ephemeral'},
    'system': ?request.system,
    if (request.tools.isNotEmpty)
      'tools': [
        for (final tool in request.tools)
          {
            'name': tool.name,
            'description': tool.description,
            'input_schema': tool.inputSchema,
            'eager_input_streaming': true,
          },
      ],
    'messages': [for (final message in request.messages) _message(message)],
  };

  static Map<String, Object?> _message(LlmMessage message) => switch (message) {
    LlmUserMessage(:final text) => {'role': 'user', 'content': text},
    LlmAssistantMessage(:final native?) when native.provider == providerId => {
      'role': 'assistant',
      'content': native.blocks,
    },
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

  static Stream<Map<String, Object?>> _sse(Stream<List<int>> bytes) async* {
    final data = StringBuffer();
    final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
    await for (final line in lines) {
      if (line.startsWith('data:')) {
        data.write(line.substring(5).trimLeft());
      } else if (line.isEmpty && data.isNotEmpty) {
        final event = jsonDecode(data.toString());
        data.clear();
        if (event is Map<String, Object?>) yield event;
      }
    }
  }

  static AppFailure _httpFailure(http.StreamedResponse response, String body) {
    final (type, message) = _error(body);
    return switch (response.statusCode) {
      401 || 403 => AiKeyInvalid(message),
      429 => RateLimited(
        retryAfter: switch (int.tryParse(
          response.headers['retry-after'] ?? '',
        )) {
          final seconds? => Duration(seconds: seconds),
          null => null,
        },
        detail: message,
      ),
      >= 500 => ServiceUnavailable(message),
      413 => AiContextTooLong(message),
      _ => _requestFailure(type, message),
    };
  }

  /// L'API n'a pas de code propre au contexte trop long, seulement un message.
  static AppFailure _requestFailure(String? type, String? message) {
    if (type == 'not_found_error') return AiModelUnknown(message);
    return (message ?? '').contains('prompt is too long')
        ? AiContextTooLong(message)
        : AiRequestInvalid(message);
  }

  static (String?, String?) _error(String body) {
    try {
      if (jsonDecode(body) case {'error': final Map<String, Object?> error}) {
        return (error['type'] as String?, error['message'] as String?);
      }
    } on FormatException {
      // Un relais peut répondre par une page HTML.
    }
    return (null, null);
  }

  /// Une erreur peut aussi arriver en cours de flux, après un code 200.
  static AppFailure _streamFailure(Map<String, Object?> event) {
    final (type, message) = _error(jsonEncode(event));
    return switch (type) {
      'authentication_error' || 'permission_error' => AiKeyInvalid(message),
      'rate_limit_error' => RateLimited(detail: message),
      'invalid_request_error' ||
      'not_found_error' => _requestFailure(type, message),
      _ => ServiceUnavailable(message),
    };
  }
}

/// Reconstitue la réponse à partir des événements du flux.
class _Reply {
  /// Par index : les blocs tels que l'API les a commencés, puis complétés.
  final Map<int, Map<String, Object?>> _blocks = {};
  final Map<int, StringBuffer> _toolInputs = {};
  String? _stopReason;
  int _inputTokens = 0;
  int _outputTokens = 0;

  LlmEvent? apply(Map<String, Object?> event) {
    switch (event) {
      case {
        'type': 'message_start',
        'message': {'usage': final Map<String, Object?> usage},
      }:
        _readUsage(usage);
      case {
        'type': 'content_block_start',
        'index': final int index,
        'content_block': final Map<String, Object?> block,
      }:
        _blocks[index] = {...block};
        if (block['type'] == 'tool_use') {
          _toolInputs[index] = StringBuffer();
          return LlmToolCallStarted(block['name'] as String);
        }
      case {
        'type': 'content_block_delta',
        'index': final int index,
        'delta': final Map<String, Object?> delta,
      }:
        return _applyDelta(index, delta);
      case {'type': 'message_delta'}:
        if (event['delta'] case {'stop_reason': final String reason}) {
          _stopReason = reason;
        }
        if (event['usage'] case final Map<String, Object?> usage) {
          _readUsage(usage);
        }
      case {'type': 'message_stop'}:
        return _finish();
    }
    return null;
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
        _toolInputs[index]?.write(delta['partial_json']);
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
      'max_tokens' => LlmStop.maxTokens,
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
        native: LlmNativeContent(ClaudeProvider.providerId, native),
      ),
      inputTokens: _inputTokens,
      outputTokens: _outputTokens,
    );
  }

  static LlmToolCall _toolCall(Map<String, Object?> block, String streamed) {
    // Un outil sans paramètre peut n'envoyer aucun fragment.
    final raw = streamed.isEmpty ? '{}' : streamed;
    Object? arguments;
    try {
      arguments = jsonDecode(raw);
    } on FormatException {
      // Signalé au modèle par l'orchestrateur.
    }
    return LlmToolCall(
      id: block['id'] as String,
      name: block['name'] as String,
      arguments: arguments is Map<String, Object?> ? arguments : null,
      rawArguments: raw,
    );
  }
}
