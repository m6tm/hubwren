import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/domain/visible_text.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/art.dart';
import '../../../core/presentation/common.dart';
import '../../../core/presentation/glass.dart';
import '../../servers/presentation/server_sessions.dart';
import '../../servers/presentation/server_status.dart';
import '../domain/tool_approval.dart';

/// Montre une confirmation. Revenir en arrière ne décide rien : elle reste en
/// attente. L'écran se ferme seul quand elle n'a plus d'objet.
Future<void> showApproval(BuildContext context, ToolApproval approval) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ApprovalScreen(approval),
      ),
    );

/// L'écran le plus sensible de l'app : ce qui est affiché est l'objet même qui
/// sera envoyé.
class ApprovalScreen extends ConsumerStatefulWidget {
  const ApprovalScreen(this.approval, {super.key});

  final ToolApproval approval;

  @override
  ConsumerState<ApprovalScreen> createState() => _ApprovalScreenState();
}

class _ApprovalScreenState extends ConsumerState<ApprovalScreen> {
  /// Les boutons attendent un instant : un appui destiné à l'écran précédent ne
  /// doit pas valoir accord.
  static const _guard = Duration(milliseconds: 600);

  late final Timer _arming;
  bool _armed = false;

  ToolApproval get _approval => widget.approval;

  @override
  void initState() {
    super.initState();
    _arming = Timer(_guard, () => setState(() => _armed = true));
    unawaited(_approval.answered.then((_) => _close()));
  }

  void _close() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    // Déjà quitté : seule l'animation de sortie continue.
    if (route == null || !route.isActive) return;
    Navigator.of(context)
      ..popUntil((other) => other == route)
      ..pop();
  }

  @override
  void dispose() {
    _arming.cancel();
    super.dispose();
  }

  Future<void> _always() async {
    final l10n = context.l10n;
    final accepted = await confirm(
      context,
      title: l10n.approvalAlwaysTitle(_approval.tool.name),
      body: l10n.approvalAlwaysBody(_approval.server.name),
      action: l10n.approvalAlwaysConfirm,
    );
    if (accepted) _approval.answer(ApprovalAnswer.alwaysAllow);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final approval = _approval;
    final tool = approval.tool;
    final session = ref.watch(serverSessionProvider(approval.server.id));
    final json = visibleJson(approval.arguments);
    VoidCallback? decide(ApprovalAnswer answer) =>
        _armed ? () => approval.answer(answer) : null;

    Widget warning(IconData icon, String text) => Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: colors.onErrorContainer)),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          approval.total > 1
              ? l10n.approvalRank(approval.position, approval.total)
              : l10n.approvalTitle,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Scrollbar(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              visibleText(tool.name),
                              style: theme.textTheme.headlineMedium,
                            ),
                          ),
                        ),
                        // Avec de grands caractères, la place va au nom.
                        if (MediaQuery.textScalerOf(context).scale(10) < 14)
                          const Illustration(Scene.consent, height: 112),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.approvalServer(
                        approval.server.name,
                        approval.server.url.host,
                      ),
                    ),
                    if (session != null) ...[
                      const SizedBox(height: 4),
                      ServerStatusLabel(session),
                    ],
                    if (session == null || !session.isConnected)
                      warning(Icons.cloud_off, l10n.approvalOffline),
                    if (approval.toolChanged)
                      warning(
                        Icons.published_with_changes,
                        l10n.approvalChanged,
                      ),
                    if (approval.fromResults.isNotEmpty)
                      warning(
                        Icons.warning_amber,
                        l10n.approvalFromResults(
                          approval.fromResults.map(visibleText).join(', '),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          tool.mayModify
                              ? Icons.edit_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: tool.mayModify
                              ? colors.tertiary
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            tool.mayModify
                                ? l10n.toolModifies
                                : l10n.approvalReadOnly,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.approvalArguments,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      approval.arguments.isEmpty
                          ? l10n.toolNoParameters
                          : json.length > 1500
                          ? l10n.approvalLong(json.length)
                          : l10n.approvalExact,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (approval.arguments.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: glassEdge(theme.brightness),
                          ),
                        ),
                        child: SelectableText(
                          json,
                          key: const Key('approval-arguments'),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                          ),
                        ),
                      ),
                    if (tool.description case final description?) ...[
                      const SizedBox(height: 20),
                      Text(
                        l10n.approvalDescription,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(visibleText(description)),
                    ],
                    const SizedBox(height: 20),
                    GlassGroup(
                      margin: EdgeInsets.zero,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.done_all),
                          title: Text(l10n.approvalAlways),
                          enabled: _armed,
                          onTap: _always,
                        ),
                        ListTile(
                          leading: const Icon(Icons.block),
                          title: Text(l10n.approvalBlock),
                          enabled: _armed,
                          onTap: decide(ApprovalAnswer.block),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Glass(
              radius: 34,
              margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: decide(ApprovalAnswer.refuse),
                      child: Text(
                        l10n.approvalRefuse,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: decide(ApprovalAnswer.allowOnce),
                      child: Text(
                        l10n.approvalAllow,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
