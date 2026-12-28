import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../app_info.dart';
import '../errors/result.dart';
import 'network_exception.dart';
import '../domain/url_policy.dart';

/// Client HTTP commun à toute l'app : politique d'URL, délais, identité et
/// redirections sûres. Ses échecs sont des [NetworkException].
///
/// Pour annuler, envoyer une [http.AbortableRequest].
class AppHttpClient extends http.BaseClient {
  AppHttpClient({
    http.Client? inner,
    this.allowedHosts,
    this.responseTimeout = const Duration(seconds: 60),
  }) : _inner =
           inner ??
           IOClient(
             HttpClient()..connectionTimeout = const Duration(seconds: 15),
           );

  final http.Client _inner;

  /// S'il est donné, seuls ces hôtes sont joignables, en HTTPS.
  final Set<String>? allowedHosts;

  /// Attente maximale du début de la réponse ; `null` pour un appelant qui gère
  /// ses propres délais, comme un outil MCP lent.
  final Duration? responseTimeout;

  static const _maxRedirects = 5;

  /// Seuls en-têtes gardés quand une redirection change d'hôte.
  static const _harmlessHeaders = {'accept', 'accept-language', 'user-agent'};

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final follow = request.followRedirects;
    var current = request
      ..followRedirects = false
      ..headers.putIfAbsent('user-agent', () => 'Hubwren/$appVersion');
    try {
      for (var redirects = 0; ; redirects++) {
        _check(current.url);
        final response = await _sendOnce(current);
        final location = response.headers['location'];
        // Rejouer un envoi de données ailleurs serait risqué : l'appelant
        // reçoit la redirection telle quelle.
        final replayable = const {'GET', 'HEAD'}.contains(current.method);
        if (!follow ||
            !replayable ||
            location == null ||
            !const {301, 302, 303, 307, 308}.contains(response.statusCode)) {
          return response;
        }
        unawaited(response.stream.listen(null).cancel());
        if (redirects == _maxRedirects) {
          throw NetworkException(const RedirectRefused(), current.url);
        }
        current = _redirect(current, current.url.resolve(location));
      }
    } catch (error, stack) {
      final failure = networkFailure(error);
      if (failure == null || error is NetworkException) rethrow;
      Error.throwWithStackTrace(NetworkException(failure, request.url), stack);
    }
  }

  void _check(Uri url) {
    final hosts = allowedHosts;
    final allowed =
        UrlPolicy.allows(url) &&
        (hosts == null || (url.scheme == 'https' && hosts.contains(url.host)));
    if (!allowed) throw NetworkException(UrlRefused(url.host), url);
  }

  Future<http.StreamedResponse> _sendOnce(http.BaseRequest request) {
    final response = _inner.send(request);
    final limit = responseTimeout;
    if (limit == null) return response;
    return response.timeout(
      limit,
      onTimeout: () {
        // Une réponse tardive est abandonnée pour libérer la connexion.
        response.then((late) => late.stream.listen(null).cancel()).ignore();
        throw TimeoutException(null, limit);
      },
    );
  }

  static http.BaseRequest _redirect(http.BaseRequest from, Uri to) {
    if (from.url.scheme == 'https' && to.scheme != 'https') {
      throw NetworkException(const RedirectRefused(), to);
    }
    final sameOrigin =
        from.url.scheme == to.scheme &&
        from.url.host == to.host &&
        from.url.port == to.port;
    return http.AbortableRequest(
        from.method,
        to,
        abortTrigger: from is http.Abortable ? from.abortTrigger : null,
      )
      ..followRedirects = false
      ..headers.addAll({
        for (final MapEntry(:key, :value) in from.headers.entries)
          if (sameOrigin || _harmlessHeaders.contains(key.toLowerCase()))
            key: value,
      });
  }

  @override
  void close() => _inner.close();
}
