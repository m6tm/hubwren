import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/startup.dart';
import '../../../core/errors/result.dart';

/// Langue choisie dans Réglages. `null` suit la langue du téléphone.
final localeProvider = NotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale?> {
  /// La valeur enregistrée est lue au démarrage, avant le premier écran.
  @override
  Locale? build() => switch (ref.watch(startupProvider).value?.languageCode) {
    final code? => Locale(code),
    null => null,
  };

  /// Applique la langue tout de suite. Rend un échec si elle n'a pas pu être
  /// enregistrée : le choix ne vaut alors que jusqu'à la fermeture.
  Future<Result<void>> select(Locale? locale) {
    state = locale;
    return ref
        .read(settingsRepositoryProvider)
        .writeLanguage(locale?.languageCode);
  }
}
