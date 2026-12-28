import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:hubwren/core/network/app_http_client.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';

import '../ai_providers/claude_wire.dart';
import '../support/llm_provider_contract.dart';

/// Faux service Claude, dans son vrai format, sur un vrai port local. Chaque
/// message consomme un [Script] ; la clé doit être [validKey].
class FakeAiServer {
  FakeAiServer._(this._server) {
    _server.listen(_answer);
  }

  static Future<FakeAiServer> start() async =>
      FakeAiServer._(await HttpServer.bind('127.0.0.1', 0));

  static const validKey = 'sk-ant-parcours-0123456789abcdef';

  final HttpServer _server;
  final _wire = ClaudeWire();
  final List<Script> scripts = [];

  /// Ce que l'app a envoyé, tel quel.
  final List<Json> requests = [];

  Future<void> close() => _server.close(force: true);

  /// Mène ici les demandes destinées à l'adresse officielle. Le reste du
  /// chemin est celui de l'app : contrôles, délais et vraies connexions.
  http.Client route(http.Client inner) => _Router(inner, _server.port);

  Future<void> _answer(HttpRequest request) async {
    final body = await utf8.decodeStream(request);
    final response = request.response;
    if (request.headers.value('x-api-key') != validKey) {
      return _json(response, _wire.error(Failing.badKey));
    }
    if (request.uri.path == '/v1/models') {
      return _json(response, (
        200,
        {
          'data': [
            {
              'id': builtInModels[AiProviderType.claude]!.first.id,
              'display_name': 'Claude Parcours',
            },
          ],
          'has_more': false,
        },
      ));
    }
    requests.add(jsonDecode(body) as Json);
    final script = scripts.isEmpty
        ? const Reply(text: ['Sans suite.'])
        : scripts.removeAt(0);
    switch (script) {
      case Fails(:final reason):
        if (reason == Failing.tooManyRequests) {
          response.headers.set('retry-after', '120');
        }
        return _json(response, _wire.error(reason));
      case Hang():
      case Reply():
        final reply = script is Reply
            ? script
            : const Reply(text: ['…'], cut: true);
        response.headers.contentType = ContentType(
          'text',
          'event-stream',
          charset: 'utf-8',
        );
        final events = [
          for (final event in _wire.events(reply))
            'event: ${event['type']}\ndata: ${jsonEncode(event)}\n\n',
        ];
        if (script is Reply && reply.cut) {
          // Annonce plus qu'il n'envoie, puis coupe : une vraie panne réseau.
          response.contentLength = 1 << 20;
          final socket = await response.detachSocket();
          socket.add(utf8.encode(events.join()));
          await socket.flush();
          return socket.destroy();
        }
        response.bufferOutput = false;
        for (final event in events) {
          response.write(event);
          await response.flush();
        }
        if (script is! Hang) return response.close();
    }
  }

  static Future<void> _json(HttpResponse response, (int, Json) answer) {
    response
      ..statusCode = answer.$1
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(answer.$2));
    return response.close();
  }
}

class _Router extends http.BaseClient {
  _Router(this._inner, this._port);

  final http.Client _inner;
  final int _port;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.host != 'api.anthropic.com') return _inner.send(request);
    final local =
        http.AbortableStreamedRequest(
            request.method,
            request.url.replace(scheme: 'http', host: '127.0.0.1', port: _port),
            abortTrigger: request is http.Abortable
                ? request.abortTrigger
                : null,
          )
          ..followRedirects = false
          ..headers.addAll(request.headers);
    local.sink.add(await request.finalize().toBytes());
    // La réponse n'arrive qu'une fois l'envoi clos.
    // ignore: unawaited_futures
    local.sink.close();
    return _inner.send(local);
  }

  @override
  void close() => _inner.close();
}

/// Le client de l'app, dont seule la destination de l'IA change.
http.Client journeyClient(FakeAiServer ai, {Duration? responseTimeout}) =>
    ai.route(AppHttpClient(responseTimeout: responseTimeout));
