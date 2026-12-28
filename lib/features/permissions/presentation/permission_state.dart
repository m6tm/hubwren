import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/mcp_server.dart';
import '../domain/action_log.dart';
import '../domain/tool_rule.dart';

final toolRulesProvider = StreamProvider.autoDispose<List<ToolRule>>(
  retry: (_, _) => null,
  (ref) => ref.watch(toolRuleRepositoryProvider).watchAll(),
);

final actionLogProvider = StreamProvider.autoDispose
    .family<List<ActionLogEntry>, ({ActionLogFilter filter, int limit})>(
      retry: (_, _) => null,
      (ref, query) => ref
          .watch(actionLogRepositoryProvider)
          .watch(filter: query.filter, limit: query.limit),
    );

String decisionLabel(AppLocalizations l10n, ToolDecision decision) =>
    switch (decision) {
      ToolDecision.ask => l10n.ruleAsk,
      ToolDecision.alwaysAllow => l10n.ruleAllow,
      ToolDecision.block => l10n.ruleBlock,
    };

/// Applique [decision]. Renoncer à la confirmation se confirme.
Future<void> changeDecision(
  BuildContext context,
  WidgetRef ref, {
  required McpServer server,
  required McpTool tool,
  required ToolDecision decision,
}) async {
  if (decision == ToolDecision.alwaysAllow) {
    final l10n = context.l10n;
    final accepted = await confirm(
      context,
      title: l10n.approvalAlwaysTitle(tool.name),
      body: l10n.approvalAlwaysBody(server.name),
      action: l10n.approvalAlwaysConfirm,
    );
    if (!accepted) return;
  }
  final result = await ref.read(toolPolicyProvider).set(server, tool, decision);
  if (result case Err(:final failure) when context.mounted) {
    showFailure(context, failure);
  }
}

class DecisionMenu extends StatelessWidget {
  const DecisionMenu({
    required this.toolName,
    required this.current,
    required this.onChanged,
    this.canAllow = true,
    super.key,
  });

  final String toolName;
  final ToolDecision current;
  final ValueChanged<ToolDecision> onChanged;

  /// Faux si l'outil n'est pas connu en ce moment : on n'approuve pas ce qu'on
  /// ne peut pas voir.
  final bool canAllow;

  @override
  Widget build(BuildContext context) => PopupMenuButton<ToolDecision>(
    tooltip: context.l10n.ruleChange(toolName),
    initialValue: current,
    onSelected: onChanged,
    itemBuilder: (_) => [
      for (final decision in ToolDecision.values)
        PopupMenuItem(
          value: decision,
          enabled: decision != ToolDecision.alwaysAllow || canAllow,
          child: Text(decisionLabel(context.l10n, decision)),
        ),
    ],
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(decisionLabel(context.l10n, current))),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    ),
  );
}
