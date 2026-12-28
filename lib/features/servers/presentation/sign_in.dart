import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/mcp_server.dart';
import '../../../core/presentation/common.dart';

/// Connexion d'un compte par le navigateur, puis connexion au serveur.
Future<void> signIn(
  BuildContext context,
  WidgetRef ref,
  McpServer server,
) async {
  final auth = ref.read(serverAuthProvider);
  final manager = ref.read(serverManagerProvider);
  final trusted = <String>{};
  while (true) {
    final cancel = Completer<void>();
    final navigator = Navigator.of(context, rootNavigator: true);
    final dialog = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(context.l10n.signInWaitTitle),
          content: Text(context.l10n.signInWaitBody),
          actions: [
            TextButton(
              onPressed: () {
                if (!cancel.isCompleted) cancel.complete();
              },
              child: Text(context.l10n.actionCancel),
            ),
          ],
        ),
      ),
    );
    unawaited(navigator.push(dialog));
    // La découverte ne sait pas s'interrompre : annuler rend la main tout de
    // suite, et la suite est ignorée.
    final result = await Future.any([
      auth.signIn(
        server.id,
        server.url,
        trustedHosts: trusted,
        cancel: cancel.future,
      ),
      cancel.future.then((_) => const Err<void>(Cancelled())),
    ]);
    if (dialog.isActive) navigator.removeRoute(dialog);
    if (!context.mounted) return;
    final l10n = context.l10n;
    switch (result) {
      case Ok():
        return manager.reconnect(server.id);
      case Err(failure: OAuthHostUntrusted(:final host)):
        final accepted = await confirm(
          context,
          title: l10n.signInTrustTitle(host),
          body: l10n.signInTrustBody(server.url.host, host),
          action: l10n.actionContinue,
        );
        if (!accepted || !trusted.add(host) || !context.mounted) return;
      case Err(:final failure):
        return showFailure(context, failure);
    }
  }
}
