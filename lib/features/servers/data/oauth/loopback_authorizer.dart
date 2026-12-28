import 'dart:async';
import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/result.dart';
import '../../domain/server_auth.dart';

/// Reçoit le retour OAuth sur une adresse locale du téléphone, permise par la
/// RFC 8252. Solution provisoire, en attendant un lien HTTPS (ADR 0002).
class LoopbackAuthorizer implements Authorizer {
  LoopbackAuthorizer({required this._doneMessage, this._open = _openBrowser});

  static const _path = '/oauth/callback';
  static const _timeout = Duration(minutes: 10);

  /// Port habituel, pour qu'un identifiant client reste valable d'une
  /// connexion à l'autre.
  static const _port = 47813;

  final String Function() _doneMessage;
  final Future<bool> Function(Uri url) _open;
  HttpServer? _server;

  static Future<bool> _openBrowser(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  static Uri _uri(int port) => Uri.parse('http://127.0.0.1:$port$_path');

  @override
  Uri get defaultRedirect => _uri(_port);

  @override
  Future<Uri> prepareRedirect({Uri? preferred}) async {
    await close();
    final server = _server = await _bind(preferred?.port ?? _port);
    return _uri(server.port);
  }

  static Future<HttpServer> _bind(int port) async {
    try {
      return await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    } on SocketException {
      // Déjà pris par une autre app.
      return HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    }
  }

  @override
  Future<Uri> authorize(Uri authorizationUrl, {Future<void>? cancel}) async {
    final server = _server!;
    final result = Completer<Uri>();
    void give(AppFailure failure) {
      if (!result.isCompleted) result.completeError(failure);
    }

    // Le navigateur peut aussi demander /favicon.ico.
    final requests = server.listen((request) async {
      final matches = request.uri.path == _path;
      request.response
        ..statusCode = matches ? HttpStatus.ok : HttpStatus.notFound
        ..headers.contentType = ContentType.text
        ..write(matches ? _doneMessage() : '');
      await request.response.close();
      if (matches && !result.isCompleted) result.complete(request.uri);
    });
    unawaited(cancel?.then((_) => give(const Cancelled())));
    final timer = Timer(_timeout, () => give(const RequestTimeout()));
    try {
      if (!await _open(authorizationUrl)) {
        give(const UnknownFailure('Navigateur indisponible'));
      }
      return await result.future;
    } finally {
      timer.cancel();
      await requests.cancel();
      await close();
    }
  }

  Future<void> close() async {
    await _server?.close();
    _server = null;
  }
}
