import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/app_info.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import 'locale_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final languages = <(Locale?, String)>[
      (null, l10n.languageSystem),
      (const Locale('fr'), l10n.languageFrench),
      (const Locale('en'), l10n.languageEnglish),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabSettings)),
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
          children: [
            ListTile(
              title: Text(l10n.aiTitle),
              subtitle: Text(l10n.aiSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.aiProviders),
            ),
            ListTile(
              title: Text(l10n.permissionsTitle),
              subtitle: Text(l10n.permissionsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(AppRoutes.permissions),
            ),
            const Divider(),
            ListTile(title: Text(l10n.settingsLanguage)),
            for (final (locale, label) in languages)
              RadioListTile<Locale?>(value: locale, title: Text(label)),
            const Divider(),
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
      ),
    );
  }
}
