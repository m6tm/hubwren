import 'dart:async';
import 'dart:io';

import 'package:mcp_dart/mcp_dart.dart' show UnauthorizedError;
import 'package:url_launcher/url_launcher.dart';

import '../features/servers/domain/mcp_client.dart';

/// PROTOTYPE : reçoit le retour OAuth sur une adresse locale du téléphone,
/// permise par la RFC 8252. Le MVP utilisera un lien HTTPS (ADR 0002).
class LoopbackAuthorizer implements McpAuthorizer {
  LoopbackAuthorizer({required this._doneMessage, this._open = _openBrowser});

  static const _path = '/oauth/callback';
  static const _timeout = Duration(minutes: 5);

  final String Function() _doneMessage;
  final Future<bool> Function(Uri url) _open;
  HttpServer? _server;

  static Future<bool> _openBrowser(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  @override
  Future<Uri> prepareRedirect() async {
    await close();
    final server = _server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    return Uri.parse('http://127.0.0.1:${server.port}$_path');
  }

  @override
  Future<Uri> authorize(Uri authorizationUrl) async {
    final server = _server!;
    try {
      if (!await _open(authorizationUrl)) {
        throw UnauthorizedError('Navigateur indisponible');
      }
      // Le navigateur peut aussi demander /favicon.ico.
      await for (final request in server.timeout(_timeout)) {
        final matches = request.uri.path == _path;
        request.response
          ..statusCode = matches ? HttpStatus.ok : HttpStatus.notFound
          ..headers.contentType = ContentType.text
          ..write(matches ? _doneMessage() : '');
        await request.response.close();
        if (matches) return request.uri;
      }
      throw UnauthorizedError('Autorisation abandonnée');
    } finally {
      await close();
    }
  }

  Future<void> close() async {
    await _server?.close();
    _server = null;
  }
}
