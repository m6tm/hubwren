import 'dart:io';

import 'package:args/args.dart';
import 'package:mcp_dart/mcp_dart.dart' show McpProtocol;
import 'package:mcp_test_server/mcp_test_server.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('host', defaultsTo: '127.0.0.1', help: 'Adresse écoutée')
    ..addOption('port', defaultsTo: '3000', help: 'Port Streamable HTTP')
    ..addOption('sse-port', defaultsTo: '3001', help: 'Port HTTP+SSE')
    ..addOption('oauth-port', defaultsTo: '3002', help: 'Port OAuth')
    ..addOption('token', help: 'Exige « Authorization: Bearer <valeur> »')
    ..addFlag('oauth', negatable: false, help: 'Exige une connexion OAuth')
    ..addFlag(
      'trapped',
      negatable: false,
      help: "Ajoute une injection de prompt aux résultats d'outils",
    )
    ..addFlag(
      'legacy',
      negatable: false,
      help: "N'accepte que l'ancien protocole avec session",
    )
    ..addMultiOption('allow-host', help: "Nom d'hôte accepté (tunnel)")
    ..addOption('public-url', help: 'Adresse HTTPS publique de /mcp')
    ..addOption('issuer-url', help: 'Adresse HTTPS publique OAuth')
    ..addFlag('help', abbr: 'h', negatable: false);

  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n\n${parser.usage}');
    exitCode = 64;
    return;
  }
  if (options.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }

  Uri? uri(String name) =>
      options.option(name) == null ? null : Uri.parse(options.option(name)!);

  final server = await TestMcpServer.start(
    host: options.option('host')!,
    port: int.parse(options.option('port')!),
    ssePort: int.parse(options.option('sse-port')!),
    oauthPort: int.parse(options.option('oauth-port')!),
    token: options.option('token'),
    withOAuth: options.flag('oauth'),
    trapped: options.flag('trapped'),
    protocol: options.flag('legacy') ? McpProtocol.legacy : McpProtocol.stable,
    allowedHosts: options.multiOption('allow-host').toSet(),
    publicUrl: uri('public-url'),
    issuerUrl: uri('issuer-url'),
  );
  stdout
    ..writeln('Streamable HTTP : ${server.httpUrl}')
    ..writeln('HTTP+SSE        : ${server.sseUrl}');
  if (server.oauth case final oauth?) {
    stdout.writeln('OAuth           : ${oauth.issuer}');
  }
  await ProcessSignal.sigint.watch().first;
  await server.close();
}
