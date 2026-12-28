import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/app_info.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../../core/presentation/glass.dart';
import 'app_lock.dart';
import 'locale_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Future<void> _changeLock(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final result = await ref
        .read(appLockProvider.notifier)
        .change(l10n, enabled: enabled);
    final message = switch (result) {
      Ok(:final value) => describeAuth(value, l10n),
      Err(:final failure) => describe(failure, l10n).message,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final languages = <(Locale?, String)>[
      (null, l10n.languageSystem),
      (const Locale('fr'), l10n.languageFrench),
      (const Locale('en'), l10n.languageEnglish),
    ];
    return Scaffold(
      appBar: bigAppBar(context, l10n.tabSettings),
      body: RadioGroup<Locale?>(
        groupValue: ref.watch(localeProvider),
        onChanged: (locale) async {
          final messenger = ScaffoldMessenger.of(context);
          final result = await ref.read(localeProvider.notifier).select(locale);
          if (result case Err(:final failure) when context.mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(describe(failure, context.l10n).message)),
            );
          }
        },
        child: ListView(
          padding: listPadding(context),
          children: [
            GlassGroup(
              children: [
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: Text(l10n.aiTitle),
                  subtitle: Text(l10n.aiSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(AppRoutes.aiProviders),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(l10n.permissionsTitle),
                  subtitle: Text(l10n.permissionsSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(AppRoutes.permissions),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint),
                  title: Text(l10n.lockTitle),
                  subtitle: Text(l10n.lockSubtitle),
                  value: ref.watch(appLockProvider),
                  onChanged: (enabled) => _changeLock(context, ref, enabled),
                ),
              ],
            ),
            SectionTitle(l10n.settingsLanguage),
            GlassGroup(
              children: [
                for (final (locale, label) in languages)
                  RadioListTile<Locale?>(value: locale, title: Text(label)),
              ],
            ),
            GlassGroup(
              children: [
                ListTile(
                  title: Text(l10n.firstStepsAgain),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go(AppRoutes.welcome),
                ),
                ListTile(
                  title: Text(l10n.aboutTitle),
                  subtitle: Text(l10n.aboutVersion(appVersion)),
                ),
                ListTile(
                  title: Text(l10n.aboutLicenses),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: l10n.appTitle,
                    applicationVersion: appVersion,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
