import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../chat/presentation/conversation_actions.dart';
import '../../settings/domain/settings_repository.dart';
import 'onboarding_state.dart';

Future<void> openStep(BuildContext context, WidgetRef ref, FirstStep step) {
  switch (step) {
    case FirstStep.key:
      context.go(AppRoutes.aiProviders);
    case FirstStep.server:
      context.go(AppRoutes.newServer);
    case FirstStep.chat:
      return startConversation(context, ref);
  }
  return Future.value();
}

String stepTitle(FirstStep step, AppLocalizations l10n) => switch (step) {
  FirstStep.key => l10n.firstStepKey,
  FirstStep.server => l10n.firstStepServer,
  FirstStep.chat => l10n.firstStepChat,
};

/// Les trois étapes, cochées une fois faites. Aucune n'est obligatoire et
/// l'ordre est libre.
class FirstStepsList extends ConsumerWidget {
  const FirstStepsList({this.beforeOpen, super.key});

  /// Appelé avant de quitter l'écran pour une étape.
  final VoidCallback? beforeOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final done = ref.watch(firstStepsDoneProvider) ?? const {};
    return Column(
      children: [
        for (final step in FirstStep.values)
          ListTile(
            leading: Icon(
              done.contains(step) ? Icons.check_circle : Icons.circle_outlined,
              color: done.contains(step)
                  ? Theme.of(context).colorScheme.primary
                  : null,
              semanticLabel: done.contains(step)
                  ? l10n.firstStepDone
                  : l10n.firstStepToDo,
            ),
            title: Text(stepTitle(step, l10n)),
            subtitle: Text(switch (step) {
              FirstStep.key => l10n.firstStepKeyBody,
              FirstStep.server => l10n.firstStepServerBody,
              FirstStep.chat => l10n.firstStepChatBody,
            }),
            trailing: done.contains(step)
                ? null
                : const Icon(Icons.chevron_right),
            onTap: done.contains(step)
                ? null
                : () {
                    beforeOpen?.call();
                    openStep(context, ref, step);
                  },
          ),
      ],
    );
  }
}

/// Rappelle l'étape suivante dans les onglets où la liste n'est pas visible, et
/// referme les premiers pas quand tout est fait.
class NextStepBar extends ConsumerWidget {
  const NextStepBar({required this.visible, super.key});

  final bool visible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (ref.watch(onboardingProvider) != OnboardingStage.steps) {
      return const SizedBox();
    }
    final done = ref.watch(firstStepsDoneProvider);
    if (done == null) return const SizedBox();
    final next = FirstStep.values.where((s) => !done.contains(s)).firstOrNull;
    if (next == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ref.read(onboardingProvider.notifier).move(OnboardingStage.done);
        }
      });
      return const SizedBox();
    }
    final here = GoRouterState.of(context).uri.path;
    final target = switch (next) {
      FirstStep.key => AppRoutes.aiProviders,
      FirstStep.server => AppRoutes.newServer,
      FirstStep.chat => null,
    };
    if (!visible || (target != null && here.startsWith(target))) {
      return const SizedBox();
    }
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: InkWell(
        onTap: () => openStep(context, ref, next),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.firstStepNext(
                    done.length + 1,
                    FirstStep.values.length,
                    stepTitle(next, l10n),
                  ),
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onSecondaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}
