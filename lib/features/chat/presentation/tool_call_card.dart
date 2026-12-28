import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/visible_text.dart';
import '../../../core/l10n/l10n.dart';
import '../../permissions/domain/tool_approval.dart';
import '../../permissions/presentation/approval_screen.dart';
import '../../permissions/presentation/tool_state_text.dart';
import '../../servers/presentation/server_sessions.dart';
import '../domain/message.dart';

/// Un appel d'outil dans le fil, replié par défaut.
class ToolCallCard extends ConsumerStatefulWidget {
  const ToolCallCard(this.call, {this.approval, super.key});

  /// Le modèle reçoit au plus cette longueur, voir `ContextWindow`.
  static const sentLength = 40000;

  final ToolCall call;

  /// Confirmation attendue pour cet appel.
  final ToolApproval? approval;

  @override
  ConsumerState<ToolCallCard> createState() => _ToolCallCardState();
}

class _ToolCallCardState extends ConsumerState<ToolCallCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final call = widget.call;
    final style = toolStateStyle(context, call.state);
    final tool = ref
        .watch(serverSessionProvider(call.serverId))
        ?.catalog
        ?.tools
        .where((tool) => tool.name == call.toolName)
        .firstOrNull;
    final result = call.result?.text;
    return Card.outlined(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(style.icon, size: 20, color: style.color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visibleText(call.toolName),
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            [
                              if (call.serverName.isNotEmpty) call.serverName,
                              style.label,
                              if (call.duration case final duration?)
                                durationText(l10n, duration),
                            ].join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                          if (tool?.mayModify ?? false)
                            Text(
                              l10n.toolModifies,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.tertiary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(_open ? Icons.expand_less : Icons.expand_more),
                  ],
                ),
              ),
            ),
          ),
          if (widget.approval case final approval?)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: FilledButton(
                onPressed: () => showApproval(context, approval),
                child: Text(l10n.approvalReview),
              ),
            ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ToolCallDetails(
                    arguments: call.arguments,
                    result: result,
                    problem: toolProblemText(l10n, call.state, call.problem),
                  ),
                  if (result != null && result.length > ToolCallCard.sentLength)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.toolResultTruncated,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
