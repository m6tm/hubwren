import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Textes hors d'un écran. [chosen] : langue des réglages, `null` pour celle du
/// téléphone.
AppLocalizations l10nFor(Locale? chosen) => lookupAppLocalizations(
  basicLocaleListResolution(
    chosen == null
        ? WidgetsBinding.instance.platformDispatcher.locales
        : [chosen],
    AppLocalizations.supportedLocales,
  ),
);
