import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../errors/failure_text.dart';
import '../errors/result.dart';
import '../l10n/l10n.dart';

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

void showFailure(BuildContext context, AppFailure failure) =>
    showMessage(context, describe(failure, context.l10n).message);

Future<void> copyText(BuildContext context, String text) async {
  final message = context.l10n.copied;
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showMessage(context, message);
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String action,
  String? body,
  String? cancel,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: body == null ? null : SingleChildScrollView(child: Text(body)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel ?? context.l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Montre l'adresse complète avant d'ouvrir le navigateur : le texte d'un lien
/// peut mentir, et une adresse peut emporter des données.
Future<void> openLink(BuildContext context, String url) async {
  final l10n = context.l10n;
  final uri = Uri.tryParse(url);
  if (uri == null || !const {'https', 'http', 'mailto'}.contains(uri.scheme)) {
    showMessage(context, l10n.linkRefused);
    return;
  }
  final accepted = await confirm(
    context,
    title: l10n.linkTitle,
    body: uri.host.isEmpty ? '$uri' : '${uri.host}\n\n$uri',
    action: l10n.linkOpen,
  );
  if (!accepted) return;
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) showMessage(context, l10n.linkFailed);
}

/// Message centré, qui se laisse aussi tirer pour rafraîchir.
class CenteredMessage extends StatelessWidget {
  const CenteredMessage({
    required this.message,
    this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
          minWidth: double.infinity,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (title case final title?) ...[
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
            ],
            Text(message, textAlign: TextAlign.center),
            if (actionLabel case final label?) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(label)),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Lignes grises à la place d'une liste en cours de chargement.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return Semantics(
      label: context.l10n.statusConnecting,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 6; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(120 + 30.0 * (i % 3), 16),
                  const SizedBox(height: 8),
                  bar(220 - 20.0 * (i % 3), 12),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
