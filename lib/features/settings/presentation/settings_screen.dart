import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';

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
        onChanged: ref.read(localeProvider.notifier).select,
        child: ListView(
          children: [
            ListTile(title: Text(l10n.settingsLanguage)),
            for (final (locale, label) in languages)
              RadioListTile<Locale?>(value: locale, title: Text(label)),
          ],
        ),
      ),
    );
  }
}
