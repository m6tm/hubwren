import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/network/logging_http_client.dart';
import 'package:hubwren/features/servers/data/mcp_dart_client.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';

/// Contre de vrais serveurs publics, donc sur demande seulement :
/// `flutter test --dart-define=LIVE=true test/servers/public_server_test.dart`
const _live = bool.fromEnvironment('LIVE');

void main() {
  for (final url in [
    'https://bigquery.googleapis.com/mcp',
    'https://mapstools.googleapis.com/mcp',
    'https://developerknowledge.googleapis.com/mcp',
  ]) {
    test('$url : connexion et liste des outils', () async {
      final log = <String>[];
      final client = McpDartClient(
        httpClient: (_) => LoggingHttpClient(
          log.add,
          inner: http.Client(),
          withHeaderNames: true,
        ),
      );
      addTearDown(client.close);
      final watch = Stopwatch()..start();
      final info = await client.connect(McpEndpoint(url: Uri.parse(url)));
      printOnFailure(log.join('\n'));
      expect(info, isA<Ok<McpServerInfo>>());
      final elapsed = watch.elapsedMilliseconds;
      final tools = await client.listTools();
      expect(
        tools,
        isA<Ok<List<McpTool>>>(),
        reason: tools is Err<List<McpTool>> ? '${tools.failure}' : null,
      );
      final list = (tools as Ok<List<McpTool>>).value;
      expect(list, isNotEmpty);
      // Sans compte Google, l'appel doit échouer proprement.
      final call = await client.callTool(list.first.name, {});
      final outcome = switch (call) {
        Ok(:final value) => 'isError=${value.isError}',
        Err(:final failure) => '$failure',
      };
      debugPrint(
        '$url ${(info as Ok<McpServerInfo>).value.protocolVersion} '
        '$elapsed ms, ${list.map((t) => t.name).join(', ')} → '
        '${list.first.name} : $outcome\n${log.join('\n')}',
      );
    }, skip: _live ? null : 'nécessite --dart-define=LIVE=true');
  }
}
