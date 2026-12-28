import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../../core/presentation/glass.dart';
import '../domain/ai_provider_config.dart';
import 'ai_state.dart';

class AiProvidersScreen extends ConsumerWidget {
  const AiProvidersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aiTitle)),
      body: switch (ref.watch(aiConfigsProvider)) {
        AsyncData(value: final configs) => ListView(
          padding: listPadding(context),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Text(l10n.aiIntro),
            ),
            GlassGroup(
              children: [
                for (final type in AiProviderType.values)
                  _ProviderTile(type: type, config: configs[type]),
              ],
            ),
          ],
        ),
        AsyncError(:final error) => CenteredMessage(
          message: error is AppFailure
              ? describe(error, l10n).message
              : l10n.errorUnknown,
          actionLabel: l10n.actionRetry,
          onAction: () => ref.invalidate(aiConfigsProvider),
        ),
        _ => const SkeletonList(),
      },
    );
  }
}

class _ProviderTile extends ConsumerWidget {
  const _ProviderTile({required this.type, required this.config});

  final AiProviderType type;
  final AiProviderConfig? config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final config = this.config;
    final tested = config?.lastTestedAt?.toLocal();
    final status = config == null
        ? l10n.aiKeyMissing
        : tested == null
        ? l10n.aiKeySaved
        : l10n.aiKeyTested(
            MaterialLocalizations.of(context).formatShortDate(tested),
          );
    return ListTile(
      title: Text(type.label),
      subtitle: Text([status, ?config?.defaultModel].join('\n')),
      isThreeLine: config != null,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(AppRoutes.aiProvider(type)),
    );
  }
}
