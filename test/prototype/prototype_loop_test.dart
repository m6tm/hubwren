import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';
import 'package:hubwren/features/servers/data/mcp_dart_client.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/prototype/prototype_loop.dart';
import 'package:mcp_test_server/mcp_test_server.dart';

/// Joue un modèle : rend les réponses prévues et garde les requêtes reçues.
class ScriptedLlm implements LlmProvider {
  ScriptedLlm(this.reply);

  final LlmEvent Function(int turn) reply;
  final List<LlmRequest> requests = [];

  @override
  Future<Result<List<LlmModel>>> listModels({Future<void>? cancel}) async =>
      const Ok([]);

  @override
  Stream<LlmEvent> send(LlmRequest request) async* {
    requests.add(request);
    yield reply(requests.length);
  }
}

LlmDone done(String text, [List<LlmToolCall> calls = const []]) => LlmDone(
  stop: calls.isEmpty ? LlmStop.endTurn : LlmStop.toolUse,
  message: LlmAssistantMessage(text: text, toolCalls: calls),
  inputTokens: 1,
  outputTokens: 1,
);

LlmToolCall call(String id, String name, Map<String, Object?>? arguments) =>
    LlmToolCall(id: id, name: name, arguments: arguments, rawArguments: '{…');

void main() {
  late TestMcpServer server;
  late McpDartClient mcp;
  late List<McpTool> tools;
  late List<TraceEvent> trace;
  late List<String> confirmed;

  setUp(() async {
    server = await TestMcpServer.start();
    mcp = McpDartClient(httpClient: (_) => http.Client());
    await mcp.connect(McpEndpoint(url: server.httpUrl));
    tools = (await mcp.listTools() as Ok<List<McpTool>>).value;
    trace = [];
    confirmed = [];
  });
  tearDown(() async {
    await mcp.close();
    await server.close();
  });

  PrototypeLoop loop(LlmProvider llm, {bool accept = true}) => PrototypeLoop(
    provider: () => llm,
    mcp: mcp,
    tools: tools,
    confirm: (tool, _) async {
      confirmed.add(tool.name);
      return accept;
    },
    trace: trace.add,
  );

  List<LlmToolResult> lastResults(ScriptedLlm llm) =>
      (llm.requests.last.messages.last as LlmToolResultsMessage).results;

  test('appel demandé → confirmation → vrai serveur → réponse', () async {
    final llm = ScriptedLlm(
      (turn) => turn == 1
          ? done('', [
              call('1', 'create_note', {'title': 'Pain'}),
              call('2', 'always_fails', {}),
              call('3', 'echo', null),
              call('4', 'fantome', {}),
            ])
          : done('Fini'),
    );
    await loop(llm).send('Note du pain');

    expect(confirmed, ['create_note', 'always_fails']);
    expect(server.notes.notes.single['title'], 'Pain');
    final results = lastResults(llm);
    expect(results.map((r) => r.callId), ['1', '2', '3', '4']);
    expect(results.map((r) => r.isError), [false, true, true, true]);
    expect((trace.last as TraceReplyEnd).done.message.text, 'Fini');
  });

  test('refus : rien n’est exécuté, le modèle est prévenu', () async {
    final llm = ScriptedLlm(
      (turn) => turn == 1
          ? done('', [
              call('1', 'create_note', {'title': 'Pain'}),
            ])
          : done("D'accord"),
    );
    final prototype = loop(llm, accept: false);
    await prototype.send('Note du pain');
    expect(server.notes.notes, isEmpty);
    expect(lastResults(llm).single.isError, true);
    await prototype.send('Autre chose');
    expect(llm.requests, hasLength(3));
  });

  test('modèle qui boucle : arrêt à 10 itérations', () async {
    final llm = ScriptedLlm((_) => done('', [call('1', 'get_time', {})]));
    await loop(llm).send('Boucle');
    expect(llm.requests, hasLength(10));
    expect(trace.last, isA<TraceLimit>());
  });

  test('échec du fournisseur : tracé, puis la conversation reprend', () async {
    final llm = ScriptedLlm(
      (turn) => turn == 1
          ? const LlmFailed(ConnectionLost('coupure'))
          : done('Bonjour'),
    );
    final prototype = loop(llm);
    await prototype.send('Bonjour');
    expect(trace.last, isA<TraceFailure>());
    await prototype.send('Encore');
    expect(trace.last, isA<TraceReplyEnd>());
  });

  test('alias valides, uniques et réversibles', () {
    McpTool tool(String name) => McpTool(name: name, inputSchema: const {});
    final aliases = PrototypeLoop.aliasTools([
      tool('files.read'),
      tool('files/read'),
      tool('é' * 100),
    ]);
    expect(aliases.keys.take(2), ['files_read', 'files_read_2']);
    expect(aliases['files_read_2']!.name, 'files/read');
    for (final alias in aliases.keys) {
      expect(alias, matches(RegExp(r'^[a-zA-Z0-9_-]{1,64}$')));
    }
  });
}
