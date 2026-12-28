import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/core/presentation/glass_nav_bar.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  late Fakes fakes;
  setUp(() => fakes = Fakes());
  Future<void> start(WidgetTester tester, Locale phoneLocale) async {
    tester.platformDispatcher.localesTestValue = [phoneLocale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakes.overrides.cast(),
        child: const HubwrenApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
  }

  Finder tab(String label) =>
      find.descendant(of: find.byType(GlassNavBar), matching: find.text(label));

  testWidgets('trois onglets en français, chacun ouvre son écran', (
    tester,
  ) async {
    await start(tester, const Locale('fr'));
    expect(find.text('Aucune conversation pour le moment.'), findsOneWidget);
    await tester.tap(tab('Serveurs'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun serveur MCP pour le moment.'), findsOneWidget);
    await tester.tap(tab('Réglages'));
    await tester.pumpAndSettle();
    expect(find.text('Langue'), findsOneWidget);
  });

  testWidgets('suit la langue du téléphone, en anglais ici', (tester) async {
    await start(tester, const Locale('en'));
    expect(tab('Servers'), findsOneWidget);
    expect(find.text('No conversations yet.'), findsOneWidget);
  });

  testWidgets('le choix de langue dans Réglages change toute l’interface', (
    tester,
  ) async {
    await start(tester, const Locale('fr'));
    await tester.tap(tab('Réglages'));
    await tester.pumpAndSettle();
    await tapText(tester, 'English');
    await tester.pumpAndSettle();
    expect(tab('Settings'), findsOneWidget);
    await tapText(tester, 'Phone language');
    await tester.pumpAndSettle();
    expect(tab('Réglages'), findsOneWidget);
  });

  testWidgets('thème sombre quand le téléphone est en sombre', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await start(tester, const Locale('fr'));
    final context = tester.element(find.byType(GlassNavBar));
    expect(Theme.of(context).brightness, Brightness.dark);
  });

  testWidgets('la langue choisie est enregistrée puis relue', (tester) async {
    await start(tester, const Locale('fr'));
    await tester.tap(tab('Réglages'));
    await tester.pumpAndSettle();
    await tapText(tester, 'English');
    await tester.pumpAndSettle();
    expect(fakes.settings.language, 'en');

    // Redémarrage : au premier affichage, aucun texte, puis l'anglais.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakes.overrides.cast(),
        child: const HubwrenApp(),
      ),
    );
    expect(find.byType(Text), findsNothing);
    await tester.pumpAndSettle();
    expect(tab('Chat'), findsOneWidget);
    expect(find.text('No conversations yet.'), findsOneWidget);
    await tester.tap(tab('Settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Phone language');
    await tester.pumpAndSettle();
    expect(fakes.settings.language, isNull);
  });

  testWidgets('langue non enregistrée : l’utilisateur est prévenu', (
    tester,
  ) async {
    await start(tester, const Locale('fr'));
    await tester.tap(tab('Réglages'));
    await tester.pumpAndSettle();
    fakes.settings.failure = const DatabaseFailure();
    await tapText(tester, 'English');
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('démarrage impossible : message traduit, puis « Réessayer »', (
    tester,
  ) async {
    fakes.settings.failure = const DatabaseFailure();
    await start(tester, const Locale('fr'));
    expect(find.text("Hubwren n'a pas pu démarrer"), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Réessayer'), findsOneWidget);
    fakes.settings.failure = null;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(tab('Chat'), findsOneWidget);
  });
}
