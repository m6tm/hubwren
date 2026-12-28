import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> start(WidgetTester tester, Locale phoneLocale) async {
    tester.platformDispatcher.localesTestValue = [phoneLocale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const ProviderScope(child: HubwrenApp()));
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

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
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(tab('Settings'), findsOneWidget);
    await tester.tap(find.text('Phone language'));
    await tester.pumpAndSettle();
    expect(tab('Réglages'), findsOneWidget);
  });

  testWidgets('thème sombre quand le téléphone est en sombre', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await start(tester, const Locale('fr'));
    final context = tester.element(find.byType(NavigationBar));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
