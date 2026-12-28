import 'dart:convert';

import '../../../core/errors/result.dart';
import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/mcp_server.dart';
import 'tool_rule.dart';

class PolicyVerdict {
  const PolicyVerdict(this.decision, {this.toolChanged = false});

  final ToolDecision decision;

  /// Un accord permanent existait, mais l'outil n'est plus le même.
  final bool toolChanged;
}

/// Décide si un outil peut s'exécuter (SEC-2). Seule une règle de l'utilisateur
/// dispense de demander : ce qu'annonce le serveur ne compte pas.
class ToolPolicy {
  ToolPolicy(this._rules, {this._now = DateTime.now});

  final ToolRuleRepository _rules;
  final DateTime Function() _now;

  Future<PolicyVerdict> evaluate(McpServer server, McpTool tool) async {
    final found = await _rules.find(server.id, tool.name);
    // Sans pouvoir lire la règle, demander reste le choix sûr.
    if (found is! Ok<ToolRule?>) return const PolicyVerdict(ToolDecision.ask);
    final rule = found.value;
    if (rule == null) return const PolicyVerdict(ToolDecision.ask);
    if (rule.decision != ToolDecision.alwaysAllow) {
      return PolicyVerdict(rule.decision);
    }
    if (!rule.invalidated &&
        rule.toolFingerprint == fingerprint(server, tool)) {
      return const PolicyVerdict(ToolDecision.alwaysAllow);
    }
    if (!rule.invalidated) {
      await _rules.save(
        ToolRule(
          serverId: rule.serverId,
          toolName: rule.toolName,
          decision: rule.decision,
          createdAt: rule.createdAt,
          toolFingerprint: rule.toolFingerprint,
          invalidated: true,
        ),
      );
    }
    return const PolicyVerdict(ToolDecision.ask, toolChanged: true);
  }

  Future<Result<void>> set(
    McpServer server,
    McpTool tool,
    ToolDecision decision,
  ) => decision == ToolDecision.ask
      ? _rules.delete(server.id, tool.name)
      : _rules.save(
          ToolRule(
            serverId: server.id,
            toolName: tool.name,
            decision: decision,
            createdAt: _now().toUtc(),
            toolFingerprint: fingerprint(server, tool),
          ),
        );

  /// Tout ce que l'utilisateur a pu lire en donnant son accord, et l'adresse du
  /// serveur. Gardé en entier plutôt que condensé : la comparaison est exacte.
  static String fingerprint(McpServer server, McpTool tool) => jsonEncode(
    _sorted({
      'url': '${server.url}',
      'name': tool.name,
      'title': tool.title,
      'description': tool.description,
      'schema': tool.inputSchema,
      'readOnly': tool.readOnlyHint,
      'destructive': tool.destructiveHint,
    }),
  );

  static Object? _sorted(Object? value) => switch (value) {
    final Map<Object?, Object?> map => {
      for (final key in map.keys.map((key) => '$key').toList()..sort())
        key: _sorted(map[key]),
    },
    final List<Object?> list => [for (final item in list) _sorted(item)],
    _ => value,
  };
}
