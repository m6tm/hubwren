import 'package:http/http.dart' as http;

/// Résume chaque échange HTTP : méthode, hôte, chemin, code et durée. Jamais de
/// corps, de paramètre d'URL ni de valeur d'en-tête.
class LoggingHttpClient extends http.BaseClient {
  LoggingHttpClient(
    this._log, {
    required this._inner,
    this.withHeaderNames = false,
  });

  /// Ajoute le nom des en-têtes envoyés, utile pour diagnostiquer un serveur.
  final bool withHeaderNames;

  final http.Client _inner;
  final void Function(String line) _log;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final uri = request.url;
    final target = '${request.method} ${uri.origin}${uri.path}';
    final headers = withHeaderNames
        ? ' [${(request.headers.keys.toList()..sort()).join(', ')}]'
        : '';
    final watch = Stopwatch()..start();
    try {
      final response = await _inner.send(request);
      _log(
        '$target → ${response.statusCode} '
        '(${watch.elapsedMilliseconds} ms, '
        '${response.headers['content-type'] ?? '-'})$headers',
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
