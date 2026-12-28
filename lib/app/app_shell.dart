import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/presentation/glass_nav_bar.dart';
import '../features/onboarding/presentation/first_steps.dart';
import '../features/servers/presentation/network_state.dart';

/// Cadre commun : la barre d'onglets et l'onglet affiché.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      // Les listes passent sous la barre de verre.
      extendBody: true,
      body: Builder(
        builder: (context) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            // Les boutons flottants se placent au-dessus de la barre.
            data: media.copyWith(
              viewPadding: media.viewPadding.copyWith(
                bottom: math.max(
                  media.viewPadding.bottom,
                  media.padding.bottom,
                ),
              ),
            ),
            child: navigationShell,
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NetworkBanner(),
            // L'onglet Chat, vide, montre déjà les étapes.
            NextStepBar(visible: navigationShell.currentIndex != 0),
            GlassNavBar(
              index: navigationShell.currentIndex,
              onSelected: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
              items: [
                (
                  icon: Icons.chat_bubble_outline,
                  selected: Icons.chat_bubble,
                  label: l10n.tabChat,
                ),
                (
                  icon: Icons.dns_outlined,
                  selected: Icons.dns,
                  label: l10n.tabServers,
                ),
                (
                  icon: Icons.settings_outlined,
                  selected: Icons.settings,
                  label: l10n.tabSettings,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
