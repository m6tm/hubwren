import 'dart:async';
import 'dart:convert';

import '../../../core/domain/cancel_token.dart';
import '../../../core/domain/new_id.dart';
import '../../../core/errors/result.dart';
import '../../ai_providers/domain/context_window.dart';
import '../../chat/domain/message.dart';
import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/server_manager.dart';
import 'action_log.dart';
import 'tool_approval.dart';
import 'tool_policy.dart';
import 'tool_rule.dart';

class ToolRequest {
  const ToolRequest({
    required this.serverId,
    required this.toolName,
    required this.arguments,
    required this.origin,
    this.serverName = '',
    this.rawArguments = '',
    this.conversationId,
    this.position = 1,
    this.total = 1,
    this.fromResults = const [],
  });

  final String serverId;
  final String serverName;
  final String toolName;

  /// `null` si le modèle a écrit un JSON illisible, gardé dans [rawArguments].
  final Map<String, Object?>? arguments;
  final String rawArguments;
  final ActionOrigin origin;
  final String? conversationId;
  final int position;
  final int total;
  final List<String> fromResults;
}

class ToolOutcome {
  const ToolOutcome(this.state, {this.result, this.problem, this.duration});

  final ToolCallState state;
  final ToolResult? result;
  final ToolProblem? problem;
  final Duration? duration;
}

/// Seul endroit de l'app qui exécute un outil, pour l'IA comme pour
/// l'utilisateur : règle → confirmation → journal → envoi → journal.
///
/// `test/architecture_test.dart` vérifie que rien d'autre n'appelle
/// `McpClient.callTool`.
class ToolExecutor {
  ToolExecutor({
    required this._servers,
    required this._policy,
    required this._log,
    this._now = DateTime.now,
    this.timeout = const Duration(minutes: 5),
  });

  /// Au-delà, un résultat n'est plus gardé en entier.
  static const maxStoredResult = 1000000;

  final ServerManager _servers;
  final ToolPolicy _policy;
  final ActionLogRepository _log;
  final DateTime Function() _now;
  final Duration timeout;

  /// [onApproval] reçoit la confirmation à montrer. [onRunning] est appelé juste
  /// avant l'envoi : son échec empêche l'appel, qui resterait sans trace.
  Future<ToolOutcome> run(
    ToolRequest request, {
    required void Function(ToolApproval approval) onApproval,
    required CancelToken cancel,
    Future<Result<void>> Function()? onRunning,
  }) async {
    final entry = ActionLogEntry(
      id: newId(),
      serverId: request.serverId,
      serverName: request.serverName,
      toolName: request.toolName,
      arguments: request.arguments ?? {'INVALID_JSON': request.rawArguments},
      origin: request.origin,
      state: ToolCallState.failed,
      startedAt: _now().toUtc(),
      conversationId: request.conversationId,
    );
    // Rien n'est parti : une seule écriture, avec l'état final.
    Future<ToolOutcome> notSent(
      ToolCallState state, [
      ToolProblem? problem,
    ]) async {
      await _log.save(entry.copyWith(state: state, problem: problem));
      return ToolOutcome(state, problem: problem);
    }

    if (request.arguments == null) {
      return notSent(ToolCallState.failed, ToolProblem.invalidArguments);
    }
    final arguments = _frozen(request.arguments)! as Map<String, Object?>;

    ActionApproval approval;
    while (true) {
      final session = _servers.session(request.serverId);
      final tool = _tool(request);
      if (session == null || !session.server.enabled || tool == null) {
        return notSent(ToolCallState.failed, ToolProblem.unknownTool);
      }
      final verdict = await _policy.evaluate(session.server, tool);
      if (cancel.isCancelled) return notSent(ToolCallState.cancelled);
      if (verdict.decision == ToolDecision.block) {
        return notSent(ToolCallState.blocked);
      }
      if (verdict.decision == ToolDecision.alwaysAllow) {
        approval = ActionApproval.rule;
        break;
      }

      final pending = ToolApproval(
        server: session.server,
        tool: tool,
        arguments: arguments,
        toolChanged: verdict.toolChanged,
        position: request.position,
        total: request.total,
        fromResults: request.fromResults,
      );
      unawaited(
        cancel.whenCancelled.then(
          (_) => pending.answer(ApprovalAnswer.cancelled),
        ),
      );
      onApproval(pending);
      final answer = await pending.answered;
      if (cancel.isCancelled) return notSent(ToolCallState.cancelled);
      switch (answer) {
        case ApprovalAnswer.cancelled:
          return notSent(ToolCallState.cancelled);
        case ApprovalAnswer.refuse:
          return notSent(ToolCallState.refused);
        case ApprovalAnswer.block:
          // Si la règle n'a pas pu être écrite, l'appel est refusé quand même
          // et l'app redemandera la prochaine fois.
          await _policy.set(session.server, tool, ToolDecision.block);
          return notSent(ToolCallState.blocked);
        case ApprovalAnswer.allowOnce || ApprovalAnswer.alwaysAllow:
          break;
      }
      // L'accord porte sur l'outil affiché. S'il a changé entre-temps, il faut
      // le montrer à nouveau.
      final now = _tool(request);
      final server = _servers.session(request.serverId)?.server;
      if (now == null ||
          server == null ||
          ToolPolicy.fingerprint(server, now) !=
              ToolPolicy.fingerprint(session.server, tool)) {
        continue;
      }
      if (answer == ApprovalAnswer.alwaysAllow) {
        await _policy.set(session.server, tool, ToolDecision.alwaysAllow);
      }
      approval = ActionApproval.once;
      break;
    }

    final client = _servers.client(request.serverId);
    if (client == null ||
        !(_servers.session(request.serverId)?.isConnected ?? false)) {
      return notSent(ToolCallState.failed, ToolProblem.offline);
    }

    final running = ActionLogEntry(
      id: entry.id,
      serverId: entry.serverId,
      serverName: entry.serverName,
      toolName: entry.toolName,
      arguments: arguments,
      origin: entry.origin,
      state: ToolCallState.running,
      startedAt: _now().toUtc(),
      approval: approval,
      conversationId: entry.conversationId,
    );
    // La trace d'abord, l'envoi ensuite (REL-3).
    if (await _log.save(running) is Err ||
        (onRunning != null && await onRunning() is Err)) {
      return notSent(ToolCallState.failed, ToolProblem.notRecorded);
    }
    if (cancel.isCancelled) return notSent(ToolCallState.cancelled);

    final response = await client.callTool(
      request.toolName,
      arguments,
      timeout: timeout,
      cancel: cancel.whenCancelled,
    );
    final outcome = _outcome(
      response,
      _now().toUtc().difference(running.startedAt),
    );
    await _log.save(
      running.copyWith(
        state: outcome.state,
        result: outcome.result?.text,
        problem: outcome.problem,
        duration: outcome.duration,
      ),
    );
    return outcome;
  }

  McpTool? _tool(ToolRequest request) => _servers
      .session(request.serverId)
      ?.catalog
      ?.tools
      .where((tool) => tool.name == request.toolName)
      .firstOrNull;

  static ToolOutcome _outcome(
    Result<McpToolResult> response,
    Duration duration,
  ) {
    switch (response) {
      case Ok(value: final value):
        return ToolOutcome(
          value.isError ? ToolCallState.failed : ToolCallState.done,
          result: ToolResult(
            truncateResult(describeContent(value.raw), maxStoredResult),
            isError: value.isError,
          ),
          duration: duration,
        );
      case Err(:final failure):
        // Dans ces cas, le serveur a pu exécuter l'outil avant la coupure.
        final uncertain = switch (failure) {
          RequestTimeout() ||
          ConnectionLost() ||
          ServiceUnavailable() ||
          Cancelled() ||
          McpProtocolError() ||
          UnknownFailure() => true,
          HttpFailure(:final status) => status >= 500,
          _ => false,
        };
        if (uncertain) {
          return ToolOutcome(
            ToolCallState.unknown,
            problem: ToolProblem.noAnswer,
            duration: duration,
          );
        }
        return ToolOutcome(
          ToolCallState.failed,
          problem: ToolProblem.rejected,
          result: switch (failure.detail) {
            final detail? => ToolResult(detail, isError: true),
            null => null,
          },
          duration: duration,
        );
    }
  }

  static Object? _frozen(Object? value) => switch (value) {
    final Map<Object?, Object?> map => Map<String, Object?>.unmodifiable({
      for (final MapEntry(:key, :value) in map.entries) '$key': _frozen(value),
    }),
    final List<Object?> list => List<Object?>.unmodifiable(list.map(_frozen)),
    _ => value,
  };
}

/// Résultat MCP en texte. Un contenu qui n'est pas du texte est seulement
/// annoncé, jamais chargé.
String describeContent(Map<String, Object?> raw) {
  String size(Object? data) =>
      data is String ? ', ${(data.length * 3 / 4 / 1024).ceil()} Ko' : '';
  final content = raw['content'];
  final parts = [
    if (content is List)
      for (final block in content)
        switch (block) {
          {'type': 'text', 'text': final String text} => text,
          {'type': 'resource', 'resource': {'text': final String text}} => text,
          {'type': 'resource', 'resource': final Map<Object?, Object?> r} =>
            '[ressource ${r['uri']}${size(r['blob'])}]',
          {'type': 'resource_link', 'uri': final Object uri} =>
            '[ressource $uri]',
          {'type': final Object type, 'mimeType': final Object mime} =>
            '[$type $mime${size(block['data'])}]',
          _ => jsonEncode(block),
        },
  ];
  if (parts.every((part) => part.trim().isEmpty)) {
    final structured = raw['structuredContent'];
    if (structured != null) return jsonEncode(structured);
  }
  return parts.join('\n');
}
