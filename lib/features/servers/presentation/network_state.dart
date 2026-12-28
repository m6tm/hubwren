import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/server_session.dart';
import 'server_sessions.dart';

/// Le téléphone est relié à un réseau. À relire au retour au premier plan :
/// Android ne prévient pas une app en arrière-plan.
final hasNetworkProvider = StreamProvider<bool>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  final out = StreamController<bool>();
  var changed = false;
  final changes = connectivity.changes.listen((value) {
    changed = true;
    out.add(value);
  });
  ref.onDispose(() {
    unawaited(changes.cancel());
    unawaited(out.close());
  });
  unawaited(
    connectivity.hasNetwork().then((value) {
      if (!changed && !out.isClosed) out.add(value);
    }),
  );
  return out.stream;
});

enum NetworkState {
  online,

  /// Un réseau, mais aucun de plusieurs serveurs n'y répond : sans doute un
  /// Wi-Fi sans internet. Une supposition, qui ne bloque rien.
  limited,
  offline,
}

final networkStateProvider = Provider<NetworkState>((ref) {
  if (!(ref.watch(hasNetworkProvider).value ?? true)) {
    return NetworkState.offline;
  }
  final active = [
    for (final session
        in ref.watch(serverSessionsProvider).value ?? const <ServerSession>[])
      if (session.server.enabled) session,
  ];
  return active.map((s) => s.server.url.host).toSet().length > 1 &&
          active.every((s) => s.phase == SessionPhase.offline)
      ? NetworkState.limited
      : NetworkState.online;
});

/// Bandeau discret, absent quand tout va bien.
class NetworkBanner extends ConsumerWidget {
  const NetworkBanner({this.offlineText, super.key});

  /// Remplace le texte habituel hors ligne.
  final String? offlineText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = switch (ref.watch(networkStateProvider)) {
      NetworkState.online => null,
      NetworkState.limited => l10n.networkLimited,
      NetworkState.offline => offlineText ?? l10n.networkOffline,
    };
    if (text == null) return const SizedBox();
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: colors.inverseSurface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.cloud_off, size: 18, color: colors.onInverseSurface),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: colors.onInverseSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
