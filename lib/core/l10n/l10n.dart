import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Langue choisie dans Réglages. `null` suit la langue du téléphone.
///
/// Le choix n'est pas encore conservé entre deux lancements : la persistance
/// arrive avec le stockage local (Sprint « MVP 1/5 — Fondations »).
final localeProvider = NotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  void select(Locale? locale) => state = locale;
}
