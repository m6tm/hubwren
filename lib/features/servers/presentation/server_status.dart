import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../domain/server_session.dart';

/// Pastille et libellé : la couleur ne porte jamais seule l'information.
class ServerStatusLabel extends StatelessWidget {
  const ServerStatusLabel(this.session, {super.key});

  final ServerSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final green = dark ? const Color(0xFF7BD88F) : const Color(0xFF166A31);
    final amber = dark ? const Color(0xFFF2C063) : const Color(0xFF8A5A00);
    final (icon, color, text) = switch (session.phase) {
      SessionPhase.disabled => (
        Icons.pause_circle_outline,
        colors.onSurfaceVariant,
        l10n.statusDisabled,
      ),
      SessionPhase.connecting => (
        Icons.sync,
        colors.onSurfaceVariant,
        l10n.statusConnecting,
      ),
      SessionPhase.connected => (
        Icons.check_circle,
        green,
        l10n.statusConnected,
      ),
      SessionPhase.authRequired => (
        Icons.lock_outline,
        amber,
        l10n.statusAuthRequired,
      ),
      SessionPhase.offline => (
        Icons.cloud_off,
        amber,
        session.willRetry ? l10n.statusOfflineRetry : l10n.statusOffline,
      ),
      SessionPhase.error => (Icons.error, colors.error, l10n.statusError),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
