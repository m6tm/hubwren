import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate, HttpException;

import 'package:http/http.dart' as http;

import '../../../core/domain/secret.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/app_http_client.dart';
import '../../../core/network/network_exception.dart';
import '../domain/llm_model.dart';
import '../domain/llm_provider.dart';

/// Lit la clé au moment de l'appel : elle n'est gardée nulle part ailleurs.
typedef ReadApiKey = Future<Result<Secret?>> Function();

typedef Json = Map<String, Object?>;

/// Partie commune des adaptateurs : clé, réseau, flux SSE, annulation.
abstract class HttpLlmProvider implements LlmProvider {
  HttpLlmProvider({
    required this._readKey,
    required http.Client client,
    required String host,
    required this.idleTimeout,
  }) : _client = AppHttpClient(
         inner: client,
         // La clé ne part jamais ailleurs (SEC-5).
         allowedHosts: {host},
         responseTimeout: idleTimeout,
       );

  final ReadApiKey _readKey;
  final http.Client _client;

  /// Silence au-delà duquel la connexion est jugée perdue.
  final Duration idleTimeout;

  Uri sendUrl(LlmRequest request);

  Map<String, String> headers(String key);

  Json body(LlmRequest request);

  LlmReply startReply(LlmRequest request);

  AppFailure httpFailure(ErrorResponse response);

  @override
  Stream<LlmEvent> send(LlmRequest request) {
    final abort = Completer<void>();
    late final StreamController<LlmEvent> out;
    void add(LlmEvent event) {
      if (!abort.isCompleted) out.add(event);
    }

    out = StreamController(
      onListen: () async {
        await _run(request, abort, add);
        unawaited(out.close());
      },
      onCancel: () {
        if (!abort.isCompleted) abort.complete();
      },
    );
    return out.stream;
  }

  Future<void> _run(
    LlmRequest request,
    Completer<void> abort,
    void Function(LlmEvent event) add,
  ) async {
    final String key;
    switch (await _key()) {
      case Ok(:final value):
        key = value;
      case Err(:final failure):
        return add(LlmFailed(failure));
    }
    if (abort.isCompleted) return;
    try {
      final response = await _client.send(
        http.AbortableRequest(
            'POST',
            sendUrl(request),
            abortTrigger: abort.future,
          )
          ..followRedirects = false
          ..headers.addAll({
            'content-type': 'application/json',
            ...headers(key),
          })
          ..body = jsonEncode(body(request)),
      );
      if (response.statusCode != 200) {
        return add(LlmFailed(await _failure(response, key)));
      }
      final reply = startReply(request);
      await for (final event in _sse(response.stream.timeout(idleTimeout))) {
        for (final update in reply.apply(event)) {
          add(update);
          if (update is LlmDone || update is LlmFailed) return;
        }
        if (abort.isCompleted) return;
      }
      add(reply.end());
    } on Object catch (error) {
      add(LlmFailed(_exception(error, key)));
    }
  }

  /// Lit un document JSON, pour la liste des modèles.
  Future<Result<Json>> getJson(Uri url, {Future<void>? cancel}) async {
    final String key;
    switch (await _key()) {
      case Ok(:final value):
        key = value;
      case Err(:final failure):
        return Err(failure);
    }
    try {
      final response = await _client.send(
        http.AbortableRequest('GET', url, abortTrigger: cancel)
          ..followRedirects = false
          ..headers.addAll(headers(key)),
      );
      if (response.statusCode != 200) {
        return Err(await _failure(response, key));
      }
      final body = await response.stream.bytesToString().timeout(idleTimeout);
      return Ok(jsonDecode(body) as Json);
    } on Object catch (error) {
      return Err(_exception(error, key));
    }
  }

  Future<Result<String>> _key() async => switch (await _readKey()) {
    Ok(value: final secret?) => Ok(secret.reveal()),
    Ok() => const Err(AiKeyInvalid('Aucune clé enregistrée')),
    Err(:final failure) => Err(failure),
  };

  Future<AppFailure> _failure(
    http.StreamedResponse response,
    String key,
  ) async {
    final body = await response.stream.bytesToString().timeout(idleTimeout);
    return httpFailure(
      // Certains services recopient la clé dans leur message d'erreur.
      ErrorResponse(
        response.statusCode,
        response.headers,
        body.replaceAll(key, '***'),
      ),
    );
  }

  static AppFailure _exception(Object error, String key) =>
      networkFailure(error) ??
      switch (error) {
        FormatException() ||
        TypeError() => const ServiceUnavailable('Réponse illisible'),
        HttpException() => const ConnectionLost(),
        _ => UnknownFailure('$error'.replaceAll(key, '***')),
      };

  static Stream<Json> _sse(Stream<List<int>> bytes) async* {
    final data = StringBuffer();
    final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
    await for (final line in lines) {
      if (line.startsWith('data:')) {
        if (data.isNotEmpty) data.write('\n');
        data.write(line.substring(5).trimLeft());
      } else if (line.isEmpty && data.isNotEmpty) {
        final event = jsonDecode('$data');
        data.clear();
        if (event is Json) yield event;
      }
    }
  }
}

/// Une réponse en cours de réception.
abstract interface class LlmReply {
  /// Un `LlmDone` ou un `LlmFailed` termine la réponse.
  Iterable<LlmEvent> apply(Json event);

  /// La connexion s'est fermée sans événement final.
  LlmEvent end();
}

class ErrorResponse {
  ErrorResponse(this.status, this.headers, String body)
    : error = _errorOf(body);

  final int status;
  final Map<String, String> headers;

  /// Vide si le corps n'est pas l'erreur JSON attendue, comme la page HTML d'un
  /// relais.
  final Json error;

  String? get message => switch (error['message']) {
    final String text => text,
    _ => null,
  };

  Duration? get retryAfter {
    final value = headers['retry-after'];
    if (value == null) return null;
    if (double.tryParse(value) case final seconds? when seconds >= 0) {
      return Duration(milliseconds: (seconds * 1000).ceil());
    }
    try {
      final wait = HttpDate.parse(value).difference(DateTime.now());
      return wait.isNegative ? Duration.zero : wait;
    } on Exception {
      return null;
    }
  }

  static Json _errorOf(String body) {
    try {
      final json = jsonDecode(body);
      // Gemini place parfois son erreur dans une liste.
      final root = json is List<Object?> ? json.firstOrNull : json;
      if (root case {'error': final Json error}) return error;
    } on FormatException {
      // Voir [error].
    }
    return const {};
  }
}

/// `null` si le modèle a produit un JSON invalide ou autre chose qu'un objet.
Json? decodeArguments(String raw) {
  try {
    final value = jsonDecode(raw);
    return value is Json ? value : null;
  } on FormatException {
    return null;
  }
}

/// Lit toutes les pages d'une liste. [next] rend `null` après la dernière.
Future<Result<List<LlmModel>>> readModelPages(
  Uri first,
  Future<Result<Json>> Function(Uri url) read, {
  required Uri? Function(Json page) next,
  required Iterable<LlmModel> Function(Json page) models,
}) async {
  final found = <LlmModel>[];
  Uri? url = first;
  // Une limite, au cas où un service tournerait en rond.
  for (var page = 0; url != null && page < 20; page++) {
    switch (await read(url)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        try {
          found.addAll(models(value));
          url = next(value);
        } on TypeError {
          return const Err(ServiceUnavailable('Liste illisible'));
        }
    }
  }
  return Ok(found);
}
