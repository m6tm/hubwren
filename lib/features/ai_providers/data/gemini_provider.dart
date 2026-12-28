import 'dart:convert';

import '../../../core/errors/result.dart';
import '../domain/llm_model.dart';
import '../domain/llm_provider.dart';
import 'http_llm_provider.dart';
import 'tool_schema.dart';

/// Adaptateur Gemini : `streamGenerateContent` en HTTP direct. La clé voyage
/// dans un en-tête, jamais dans l'adresse.
class GeminiProvider extends HttpLlmProvider {
  GeminiProvider({
    required super.readKey,
    required super.client,
    // Un modèle peut réfléchir plusieurs minutes sans rien envoyer.
    super.idleTimeout = const Duration(minutes: 4),
  }) : super(host: _host);

  static const _host = 'generativelanguage.googleapis.com';

  /// Valeur prévue par Google pour un appel qui ne vient pas de Gemini.
  static const _foreignSignature = 'context_engineering_is_the_way_to_go';

  @override
  Uri sendUrl(LlmRequest request) => Uri.https(
    _host,
    '/v1beta/models/${request.model}:streamGenerateContent',
    {'alt': 'sse'},
  );

  @override
  Map<String, String> headers(String key) => {'x-goog-api-key': key};

  @override
  LlmReply startReply(LlmRequest request) => _Reply(request.model);

  @override
  Json body(LlmRequest request) => {
    if (request.system case final system?)
      'systemInstruction': {
        'parts': [
          {'text': system},
        ],
      },
    if (request.maxOutputTokens case final limit?)
      'generationConfig': {'maxOutputTokens': limit},
    if (request.tools.isNotEmpty)
      'tools': [
        {
          'functionDeclarations': [
            for (final tool in request.tools)
              {
                'name': tool.name,
                'description': tool.description,
                'parameters': ?geminiSchema(tool.inputSchema),
              },
          ],
        },
      ],
    'contents': _contents(request),
  };

  static List<Json> _contents(LlmRequest request) {
    /// Nom de chaque appel, exigé avec son résultat.
    final names = <String, String>{};

    /// Appels sans identifiant dans la réponse d'origine.
    final unnamed = <String>{};
    Json assistant(LlmAssistantMessage message) {
      for (final call in message.toolCalls) {
        names[call.id] = call.name;
      }
      if (message.native case final native?
          when native.source == _source(request.model)) {
        final parts = native.blocks.where((p) => p['functionCall'] is Json);
        for (final (index, part) in parts.indexed) {
          final id = (part['functionCall']! as Json)['id'];
          if (id == null && index < message.toolCalls.length) {
            unnamed.add(message.toolCalls[index].id);
          }
        }
        return {'role': 'model', 'parts': native.blocks};
      }
      return {
        'role': 'model',
        'parts': [
          if (message.text.isNotEmpty || message.toolCalls.isEmpty)
            {'text': message.text},
          for (final (index, call) in message.toolCalls.indexed)
            {
              'functionCall': {
                'id': call.id,
                'name': call.name,
                'args': call.arguments ?? {'INVALID_JSON': call.rawArguments},
              },
              if (index == 0 && !request.model.startsWith('gemini-2'))
                'thoughtSignature': _foreignSignature,
            },
        ],
      };
    }

    return [
      for (final message in request.messages)
        switch (message) {
          LlmUserMessage(:final text) => {
            'role': 'user',
            'parts': [
              {'text': text},
            ],
          },
          LlmAssistantMessage() => assistant(message),
          LlmToolResultsMessage(:final results) => {
            'role': 'user',
            'parts': [
              for (final result in results)
                {
                  'functionResponse': {
                    if (!unnamed.contains(result.callId)) 'id': result.callId,
                    'name': names[result.callId] ?? result.callId,
                    'response': {
                      result.isError ? 'error' : 'output': result.content,
                    },
                  },
                },
            ],
          },
        },
    ];
  }

  static String _source(String model) => 'gemini/$model';

  /// L'API ne dit pas si un modèle accepte les outils. Ceux-ci ne conversent
  /// pas.
  static final _other = RegExp(
    'embedding|image|tts|live|audio|transcribe|robotics|computer|aqa',
  );
  static final _knownForTools = RegExp(
    r'^gemini-(?:2\.5|3(?:\.\d+)?)-(?:flash|pro)|^gemini-4-argon|'
    r'^gemini-(?:flash|pro)-latest',
  );

  @override
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel}) {
    Uri page([String? token]) => Uri.https(_host, '/v1beta/models', {
      'pageSize': '1000',
      'pageToken': ?token,
    });
    return readModelPages(
      page(),
      (url) => getJson(url, cancel: cancel),
      next: (json) => switch (json['nextPageToken']) {
        final String token when token.isNotEmpty => page(token),
        _ => null,
      },
      models: (json) => [
        for (final model
            in ((json['models'] ?? const <Object?>[]) as List<Object?>)
                .cast<Json>())
          if (model['supportedGenerationMethods'] case final List<Object?> m
              when m.contains('generateContent'))
            if ((model['name']! as String).replaceFirst('models/', '')
                case final id when !id.contains(_other))
              LlmModel(
                id: id,
                name: model['displayName'] as String?,
                contextWindow: model['inputTokenLimit'] as int?,
                maxOutputTokens: model['outputTokenLimit'] as int?,
                supportsTools: id.contains(_knownForTools) ? true : null,
              ),
      ],
    );
  }

  @override
  AppFailure httpFailure(ErrorResponse response) =>
      _failure(response.status, response.error, response.retryAfter);

  static AppFailure _failure(int status, Json error, [Duration? retryAfter]) {
    final message = switch (error['message']) {
      final String text => text,
      _ => null,
    };
    final details = [
      if (error['details'] case final List<Object?> list)
        ...list.whereType<Json>(),
    ];
    final reasons = details.map((detail) => detail['reason']);
    final tooLong = RegExp(
      'token count.*exceeds|input context is too long',
      caseSensitive: false,
    ).hasMatch(message ?? '');
    return switch (status) {
      400 when reasons.contains('API_KEY_INVALID') => AiKeyInvalid(message),
      401 || 403 => AiKeyInvalid(message),
      402 => AiQuotaExceeded(message),
      404 => AiModelUnknown(message),
      _ when tooLong => AiContextTooLong(message),
      // Un quota par jour ne se débloque pas en attendant un peu.
      429 when jsonEncode(details).contains('PerDay') => AiQuotaExceeded(
        message,
      ),
      429 => RateLimited(
        retryAfter: _retryDelay(details) ?? retryAfter,
        detail: message,
      ),
      >= 500 => ServiceUnavailable(message),
      _ => AiRequestInvalid(message),
    };
  }

  /// Écrit comme `"37s"` ou `"1.5s"`.
  static Duration? _retryDelay(List<Json> details) {
    for (final detail in details) {
      if (detail['retryDelay'] case final String text) {
        final seconds = double.tryParse(text.replaceFirst('s', ''));
        if (seconds != null) {
          return Duration(milliseconds: (seconds * 1000).ceil());
        }
      }
    }
    return null;
  }
}

class _Reply implements LlmReply {
  _Reply(this._model);

  final String _model;
  final _text = StringBuffer();
  final List<Json> _parts = [];
  final List<LlmToolCall> _calls = [];
  String? _responseId;
  String? _finishReason;
  int _inputTokens = 0;
  int _outputTokens = 0;

  @override
  Iterable<LlmEvent> apply(Json event) {
    if (event['error'] case final Json error) {
      final code = error['code'];
      return [
        LlmFailed(GeminiProvider._failure(code is int ? code : 500, error)),
      ];
    }
    final events = <LlmEvent>[];
    _responseId ??= event['responseId'] as String?;
    if (event['usageMetadata'] case final Json usage) {
      int read(String field) => (usage[field] as int?) ?? 0;
      _inputTokens = read('promptTokenCount');
      _outputTokens = read('candidatesTokenCount') + read('thoughtsTokenCount');
      events.add(
        LlmUsage(inputTokens: _inputTokens, outputTokens: _outputTokens),
      );
    }
    if (event['promptFeedback'] case {'blockReason': _?}) {
      return [...events, _done(LlmStop.refusal)];
    }
    final candidates = event['candidates'];
    if (candidates is! List<Object?> || candidates.isEmpty) return events;
    final candidate = candidates.first! as Json;
    if (candidate['content'] case {'parts': final List<Object?> parts}) {
      for (final part in parts.cast<Json>()) {
        events.addAll(_add(part));
      }
    }
    if (candidate['finishReason'] case final String reason) {
      _finishReason = reason;
    }
    return events;
  }

  Iterable<LlmEvent> _add(Json part) {
    if (part['functionCall'] case final Json function) {
      _parts.add(part);
      final arguments = switch (function['args']) {
        final Json args => args,
        _ => const <String, Object?>{},
      };
      final call = LlmToolCall(
        id: switch (function['id']) {
          final String id when id.isNotEmpty => id,
          // Unique dans la conversation, et gardé ensuite avec le message.
          _ => 'gemini_${_responseId ?? _fallbackId()}_${_calls.length}',
        },
        name: function['name']! as String,
        arguments: arguments,
        rawArguments: jsonEncode(arguments),
      );
      _calls.add(call);
      return [
        LlmToolCallStarted(call.id, call.name),
        LlmToolCallArgumentsDelta(call.id, call.rawArguments),
        LlmToolCallComplete(call),
      ];
    }
    final text = part['text'];
    if (part['thought'] == true) {
      if (part.containsKey('thoughtSignature')) _parts.add(part);
      return const [];
    }
    if (text is! String) {
      _parts.add(part);
      return const [];
    }
    // Une signature doit revenir dans son propre morceau.
    if (part.length == 1 &&
        _parts.isNotEmpty &&
        _parts.last.length == 1 &&
        _parts.last['text'] is String) {
      _parts.last = {'text': '${_parts.last['text']}$text'};
    } else if (text.isNotEmpty || part.length > 1) {
      _parts.add(part);
    }
    if (text.isEmpty) return const [];
    _text.write(text);
    return [LlmTextDelta(text)];
  }

  String _fallbackId() =>
      _responseId = '${DateTime.now().microsecondsSinceEpoch}';

  /// Gemini n'a pas d'événement final : la raison d'arrêt en tient lieu.
  @override
  LlmEvent end() => switch (_finishReason) {
    null => const LlmFailed(ConnectionLost('Réponse interrompue')),
    'STOP' => _done(_calls.isEmpty ? LlmStop.endTurn : LlmStop.toolUse),
    'MAX_TOKENS' => _done(LlmStop.maxTokens),
    'SAFETY' ||
    'RECITATION' ||
    'BLOCKLIST' ||
    'PROHIBITED_CONTENT' ||
    'SPII' => _done(LlmStop.refusal),
    // Le modèle a mal écrit un appel : une nouvelle demande peut réussir.
    'MALFORMED_FUNCTION_CALL' ||
    'UNEXPECTED_TOOL_CALL' ||
    'MALFORMED_RESPONSE' => LlmFailed(ServiceUnavailable(_finishReason)),
    _ => _done(LlmStop.other),
  };

  LlmDone _done(LlmStop stop) {
    final complete = stop == LlmStop.endTurn || stop == LlmStop.toolUse;
    return LlmDone(
      stop: stop,
      message: LlmAssistantMessage(
        text: '$_text',
        toolCalls: complete ? _calls : const [],
        native: complete && _parts.isNotEmpty
            ? LlmNativeContent(GeminiProvider._source(_model), _parts)
            : null,
      ),
      inputTokens: _inputTokens,
      outputTokens: _outputTokens,
    );
  }
}
