import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/di/domain_providers.dart';
import 'package:hubwren/core/domain/cancel_token.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/permissions/domain/action_log.dart';
import 'package:hubwren/features/permissions/domain/tool_approval.dart';
import 'package:hubwren/features/permissions/domain/tool_executor.dart';
import 'package:hubwren/features/permissions/domain/tool_policy.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';

import '../support/chat_world.dart';

void main() {
  late ChatWorld world;
  late List<ToolApproval> asked;
  setUp(() {
    world = ChatWorld();
    asked = [];
  });

  McpServer server() => world.fakes.servers.rows['s']!;
  McpTool echo() => world.client.tools.first;

  Future<ToolOutcome> run({
    ApprovalAnswer? answer = ApprovalAnswer.allowOnce,
    String tool = 'echo',
    CancelToken? cancel,
    void Function()? onAsked,
    Future<Result<void>> Function()? onRunning,
  }) => world.container
      .read(toolExecutorProvider)
      .run(
        ToolRequest(
          serverId: 's',
          serverName: 'Notes',
          toolName: tool,
          arguments: const {'text': 'a'},
          origin: ActionOrigin.manual,
        ),
        cancel: cancel ?? CancelToken(),
        onRunning: onRunning,
        onApproval: (approval) {
          asked.add(approval);
          onAsked?.call();
          if (answer != null) approval.answer(answer);
        },
      );

  void rule(ToolDecision decision, {String server = 's', McpTool? tool}) =>
      world.fakes.toolRules.rows[(server, 'echo')] = ToolRule(
        serverId: server,
        toolName: 'echo',
        decision: decision,
        createdAt: chatDay,
        toolFingerprint: ToolPolicy.fingerprint(
          world.fakes.servers.rows['s']!,
          tool ?? echo(),
        ),
      );

  test('sans règle, demander, même en lecture seule', () async {
    await world.start();
    expect(echo().readOnlyHint, true);
    final outcome = await run();
    expect(asked, hasLength(1));
    expect(outcome.state, ToolCallState.done);
    expect(outcome.result!.text, 'fait');
    expect(world.fakes.toolRules.rows, isEmpty);
    expect(
      world.fakes.actionLog.rows.values.single.approval,
      ActionApproval.once,
    );
  });

  test('règles : autoriser sans demander, bloquer sans demander', () async {
    await world.start();
    rule(ToolDecision.alwaysAllow);
    expect((await run()).state, ToolCallState.done);
    expect(
      world.fakes.actionLog.rows.values.single.approval,
      ActionApproval.rule,
    );
    rule(ToolDecision.block);
    expect((await run()).state, ToolCallState.blocked);
    expect(asked, isEmpty);
    expect(world.client.calls, hasLength(1));
  });

  test('la règle d’un homonyme d’un autre serveur ne compte pas', () async {
    await world.start();
    rule(ToolDecision.alwaysAllow, server: 'autre');
    await run();
    expect(asked, hasLength(1));
  });

  test('outil ou adresse changés : l’accord permanent tombe', () async {
    await world.start();
    for (final old in [
      McpTool(name: 'echo', inputSchema: echo().inputSchema),
      McpTool(
        name: 'echo',
        description: echo().description,
        inputSchema: const {'type': 'object'},
        readOnlyHint: true,
      ),
    ]) {
      rule(ToolDecision.alwaysAllow, tool: old);
      asked.clear();
      await run();
      expect(asked.single.toolChanged, true);
      expect(world.fakes.toolRules.rows[('s', 'echo')]!.invalidated, true);
    }
    expect(
      ToolPolicy.fingerprint(server(), echo()),
      isNot(
        ToolPolicy.fingerprint(
          McpServer(
            id: 's',
            name: 'Notes',
            url: Uri.parse('https://autre.example/mcp'),
          ),
          echo(),
        ),
      ),
    );
  });

  test('règles illisibles : demander', () async {
    await world.start();
    rule(ToolDecision.alwaysAllow);
    world.fakes.toolRules.failure = const DatabaseFailure();
    await run();
    expect(asked, hasLength(1));
  });

  test('outil modifié pendant la confirmation : montré à nouveau', () async {
    await world.start();
    var changed = false;
    final outcome = run(answer: null);
    await pumpEventQueue();
    world.client.tools = [
      const McpTool(name: 'echo', description: 'Autre', inputSchema: {}),
    ];
    await world.container.read(serverManagerProvider).refresh('s');
    await pumpEventQueue();
    asked.single.answer(ApprovalAnswer.alwaysAllow);
    await pumpEventQueue();
    expect(asked, hasLength(2));
    expect(world.client.calls, isEmpty);
    expect(world.fakes.toolRules.rows, isEmpty);
    changed = asked.last.tool.description == 'Autre';
    expect(changed, true);
    asked.last.answer(ApprovalAnswer.allowOnce);
    expect((await outcome).state, ToolCallState.done);
  });

  test('sans trace possible, rien ne part', () async {
    await world.start();
    world.fakes.actionLog.failure = const DatabaseFailure();
    expect((await run()).problem, ToolProblem.notRecorded);
    world.fakes.actionLog.failure = null;
    expect(
      (await run(onRunning: () async => const Err(DatabaseFailure()))).problem,
      ToolProblem.notRecorded,
    );
    expect(world.client.calls, isEmpty);
  });

  test('échecs certains et incertains', () async {
    await world.start();
    for (final (failure, state) in [
      (const RequestTimeout(), ToolCallState.unknown),
      (const ConnectionLost(), ToolCallState.unknown),
      (const HttpFailure(503), ToolCallState.unknown),
      (const HttpFailure(400), ToolCallState.failed),
      (const McpServerError(-32602), ToolCallState.failed),
    ]) {
      world.client.callResult = Err(failure);
      expect((await run()).state, state, reason: '$failure');
    }
  });

  test('chaque issue laisse une trace', () async {
    await world.start();
    await run(answer: ApprovalAnswer.refuse);
    await run(tool: 'absent');
    await run(answer: ApprovalAnswer.block);
    await run();
    final cancel = CancelToken();
    final stopped = run(
      tool: 'create_note',
      answer: null,
      cancel: cancel,
      onAsked: cancel.cancel,
    );
    expect((await stopped).state, ToolCallState.cancelled);
    expect(world.fakes.actionLog.states, [
      ToolCallState.refused,
      ToolCallState.failed,
      ToolCallState.blocked,
      ToolCallState.blocked,
      ToolCallState.cancelled,
    ]);
    expect(world.client.calls, isEmpty);
  });

  test('les paramètres montrés ne peuvent plus changer', () async {
    await world.start();
    final pending = run(answer: null);
    await pumpEventQueue();
    expect(() => asked.single.arguments['text'] = 'b', throwsUnsupportedError);
    asked.single.answer(ApprovalAnswer.allowOnce);
    await pending;
    expect(world.client.calls.single.$2, same(asked.single.arguments));
  });

  test('contenu non textuel : annoncé, jamais chargé', () {
    expect(
      describeContent({
        'content': [
          {'type': 'text', 'text': 'a'},
          {'type': 'image', 'mimeType': 'image/png', 'data': 'A' * 4096},
          {'type': 'resource_link', 'uri': 'https://x.example/i.png'},
        ],
      }),
      'a\n[image image/png, 3 Ko]\n[ressource https://x.example/i.png]',
    );
    expect(
      describeContent({
        'content': const <Object?>[],
        'structuredContent': {'a': 1},
      }),
      '{"a":1}',
    );
  });
}
