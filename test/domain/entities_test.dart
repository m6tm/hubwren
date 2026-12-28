import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/domain/new_id.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';

void main() {
  final now = DateTime.utc(2026, 12, 28);
  McpServer server({Map<String, String> headers = const {}, String? url}) =>
      McpServer(
        id: 's1',
        name: 'Notes',
        url: Uri.parse(url ?? 'https://a.example/mcp'),
        headers: headers,
      );

  test('égalité par valeur, y compris dans le JSON imbriqué', () {
    ToolCall call(int n) => ToolCall(
      id: 'a',
      serverId: 's',
      toolName: 't',
      arguments: {
        'l': [
          1,
          {'n': n},
        ],
      },
    );
    expect(call(1), call(1));
    expect(call(1).hashCode, call(1).hashCode);
    expect(call(1), isNot(call(2)));
    expect(
      server(headers: {'X-Lang': 'fr'}),
      server(headers: {'X-Lang': 'fr'}),
    );
  });

  test('copyWith garde le reste, et peut effacer', () {
    final typed = server().copyWith(transport: () => McpTransport.sse);
    expect(typed.copyWith(name: 'B').transport, McpTransport.sse);
    expect(typed.copyWith(transport: () => null), server());
  });

  test('un serveur refuse de porter un secret', () {
    for (final headers in [
      {'Authorization': 'x'},
      {'X-Api-Key': 'x'},
      {'Cookie': 'x'},
      {'X-Perso': 'Bearer abcdefgh'},
      {'X-Perso': 'sk-abcdefghij'},
    ]) {
      expect(() => server(headers: headers), throwsArgumentError);
    }
    for (final url in [
      'https://a.example/mcp?api_key=abc',
      'https://a.example/mcp?access-token=abc',
      'https://u:p@a.example/mcp',
    ]) {
      expect(() => server(url: url), throwsArgumentError);
    }
    expect(server(url: 'https://a.example/mcp?lang=fr').url.query, 'lang=fr');
    expect(() => server().headers['a'] = 'b', throwsUnsupportedError);
  });

  test(
    '« toujours autoriser » exige une empreinte et cède si l’outil change',
    () {
      ToolRule rule(
        ToolDecision decision, {
        String? print,
        bool stale = false,
      }) => ToolRule(
        serverId: 's',
        toolName: 't',
        decision: decision,
        createdAt: now,
        toolFingerprint: print,
        invalidated: stale,
      );
      expect(() => rule(ToolDecision.alwaysAllow), throwsArgumentError);
      expect(
        rule(ToolDecision.alwaysAllow, print: 'x').effectiveDecision,
        ToolDecision.alwaysAllow,
      );
      expect(
        rule(
          ToolDecision.alwaysAllow,
          print: 'x',
          stale: true,
        ).effectiveDecision,
        ToolDecision.ask,
      );
      // Un blocage reste un blocage.
      expect(
        rule(ToolDecision.block, stale: true).effectiveDecision,
        ToolDecision.block,
      );
    },
  );

  test('noms du coffre : aucun ne peut en imiter un autre', () {
    expect(SecretKey.aiKey('claude').name, 'ai_key/claude');
    expect(SecretKey.oauthAccess('s1').name, 'oauth/s1/access');
    expect(SecretKey.header('s1', 'X-Api-Key').name, 'header/s1/x-api-key');
    expect(SecretKey.header('s1', 'a/b').belongsToServer('s1'), true);
    expect(SecretKey.oauthClient('s10').belongsToServer('s1'), false);
    expect(SecretKey.header('s1/x', 'a').belongsToServer('s1'), false);
    expect(SecretKey.aiKey('s1').belongsToServer('s1'), false);
  });

  test('identifiants uniques', () {
    expect({for (var i = 0; i < 1000; i++) newId()}, hasLength(1000));
    expect(newId(), matches(RegExp(r'^[0-9a-f]{32}$')));
  });
}
