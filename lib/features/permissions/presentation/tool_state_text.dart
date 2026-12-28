import 'package:material_ui/material_ui.dart';

import '../../../core/domain/visible_text.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../chat/domain/message.dart';

/// Libellé, icône et couleur d'un état. La couleur ne porte jamais seule
/// l'information.
({String label, IconData icon, Color color}) toolStateStyle(
  BuildContext context,
  ToolCallState state,
) {
  final l10n = context.l10n;
  final colors = Theme.of(context).colorScheme;
  final muted = colors.onSurfaceVariant;
  final green = Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF7BD88F)
      : const Color(0xFF166A31);
  return switch (state) {
    ToolCallState.awaitingConfirmation => (
      label: l10n.toolStateWaiting,
      icon: Icons.pan_tool_outlined,
      color: colors.tertiary,
    ),
    ToolCallState.authorized || ToolCallState.running => (
      label: l10n.toolStateRunning,
      icon: Icons.sync,
      color: colors.primary,
    ),
    ToolCallState.done => (
      label: l10n.toolStateDone,
      icon: Icons.check_circle,
      color: green,
    ),
    ToolCallState.failed => (
      label: l10n.toolStateFailed,
      icon: Icons.error,
      color: colors.error,
    ),
    ToolCallState.refused => (
      label: l10n.toolStateRefused,
      icon: Icons.do_not_disturb_on_outlined,
      color: muted,
    ),
    ToolCallState.blocked => (
      label: l10n.toolStateBlocked,
      icon: Icons.block,
      color: muted,
    ),
    ToolCallState.cancelled => (
      label: l10n.toolStateCancelled,
      icon: Icons.cancel_outlined,
      color: muted,
    ),
    ToolCallState.unknown => (
      label: l10n.toolStateUnknown,
      icon: Icons.help_outline,
      color: colors.error,
    ),
  };
}

String? toolProblemText(
  AppLocalizations l10n,
  ToolCallState state,
  ToolProblem? problem,
) => switch (problem) {
  ToolProblem.unknownTool => l10n.toolProblemUnknown,
  ToolProblem.invalidArguments => l10n.toolProblemArguments,
  ToolProblem.offline => l10n.toolProblemOffline,
  ToolProblem.notRecorded => l10n.toolProblemNotRecorded,
  ToolProblem.rejected => l10n.toolProblemRejected,
  ToolProblem.noAnswer => l10n.toolProblemNoAnswer,
  null => state == ToolCallState.unknown ? l10n.toolProblemNoAnswer : null,
};

String durationText(AppLocalizations l10n, Duration duration) =>
    duration.inSeconds < 1
    ? l10n.durationMs(duration.inMilliseconds)
    : l10n.durationSeconds((duration.inMilliseconds / 1000).toStringAsFixed(1));

/// Paramètres et résultat, à plat : ni Markdown, ni lien, ni image (SEC-3).
class ToolCallDetails extends StatelessWidget {
  const ToolCallDetails({
    required this.arguments,
    this.result,
    this.problem,
    super.key,
  });

  /// Longueur montrée avant « Voir tout ».
  static const _preview = 1500;

  final Map<String, Object?> arguments;
  final String? result;
  final String? problem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final json = visibleJson(arguments);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (problem case final problem?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(problem),
          ),
        _section(context, l10n.toolParameters, json),
        if (result case final result?) ...[
          const SizedBox(height: 8),
          _section(
            context,
            l10n.toolResult,
            result.trim().isEmpty ? l10n.toolResultEmpty : visibleText(result),
          ),
        ],
      ],
    );
  }

  Widget _section(BuildContext context, String title, String text) {
    final l10n = context.l10n;
    final long = text.length > _preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            IconButton(
              tooltip: l10n.copyNamed(title),
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () => copyText(context, text),
            ),
          ],
        ),
        Text(
          long ? '${text.substring(0, _preview)}…' : text,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
        if (long)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(builder: (_) => _FullText(title, text)),
            ),
            child: Text(l10n.showAll),
          ),
      ],
    );
  }
}

/// Un long texte par morceaux, construits seulement quand ils sont visibles.
class _FullText extends StatelessWidget {
  _FullText(this.title, String text) : _parts = _split(text);

  final String title;
  final List<String> _parts;

  static List<String> _split(String text) {
    final parts = <String>[];
    var start = 0;
    while (start < text.length) {
      var end = start + 2000;
      if (end >= text.length) {
        end = text.length;
      } else {
        final line = text.lastIndexOf('\n', end);
        if (line > start) {
          end = line + 1;
        } else if ((text.codeUnitAt(end - 1) & 0xfc00) == 0xd800) {
          end--;
        }
      }
      final part = text.substring(start, end);
      parts.add(
        part.endsWith('\n') ? part.substring(0, part.length - 1) : part,
      );
      start = end;
    }
    return parts;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _parts.length,
        itemBuilder: (_, index) => Text(
          _parts[index],
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
      ),
    ),
  );
}
