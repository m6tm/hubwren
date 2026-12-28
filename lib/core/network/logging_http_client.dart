import 'package:http/http.dart' as http;

/// Journalise les échanges HTTP sans jamais exposer de secret : ni valeur
/// d'en-tête, ni paramètre d'URL, ni corps.
class LoggingHttpClient extends http.BaseClient {
  LoggingHttpClient(this._log, [http.Client? inner])
    : _inner = inner ?? http.Client();

  final http.Client _inner;
  final void Function(String line) _log;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final uri = request.url;
    final target = '${request.method} ${uri.origin}${uri.path}';
    final headers = (request.headers.keys.toList()..sort()).join(', ');
    final watch = Stopwatch()..start();
    try {
      final response = await _inner.send(request);
      _log(
        '$target → ${response.statusCode} '
        '(${watch.elapsedMilliseconds} ms, '
        '${response.headers['content-type'] ?? '-'}) [$headers]',
      );
      return response;
    } on Exception catch (error) {
      _log('$target → ${error.runtimeType} (${watch.elapsedMilliseconds} ms)');
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}
