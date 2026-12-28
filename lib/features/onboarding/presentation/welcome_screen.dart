import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../settings/domain/settings_repository.dart';
import 'first_steps.dart';
import 'onboarding_state.dart';

/// Premier écran au premier lancement. Ne bloque rien : « Plus tard » suffit.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final done = ref.watch(firstStepsDoneProvider) ?? const {};
    final next = FirstStep.values.where((s) => !done.contains(s)).firstOrNull;
    void leave() =>
        ref.read(onboardingProvider.notifier).move(OnboardingStage.steps);
    Widget point(IconData icon, String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, color: theme.colorScheme.primary)),
          const SizedBox(width: 16),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 32),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.welcomeTitle,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                  ),
                  point(Icons.chat_bubble_outline, l10n.welcomeWhat),
                  point(Icons.smartphone, l10n.welcomeLocal),
                  point(Icons.verified_user_outlined, l10n.welcomeConfirm),
                  const SizedBox(height: 8),
                  FirstStepsList(beforeOpen: leave),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (next != null)
                    FilledButton(
                      onPressed: () {
                        leave();
                        openStep(context, ref, next);
                      },
                      child: Text(l10n.welcomeStart),
                    ),
                  TextButton(
                    onPressed: () {
                      leave();
                      context.go(AppRoutes.chat);
                    },
                    child: Text(
                      next == null ? l10n.welcomeClose : l10n.welcomeLater,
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
