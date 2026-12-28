import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/core/domain/device_auth.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/settings/presentation/app_lock.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  late Fakes fakes;
  late DateTime now;
  setUp(() {
    fakes = Fakes();
    now = DateTime(2026, 12, 28, 9);
  });

  Future<void> start(
    WidgetTester tester, {
    double textScale = 1,
    Size size = const Size(360, 740),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..localesTestValue = const [Locale('fr')]
      ..textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakes.overrides.cast(),
          lockClockProvider.overrideWithValue(() => now),
        ],
        child: const HubwrenApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> leave(WidgetTester tester, Duration time) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    now = now.add(time);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  final locked = find.text('Déverrouiller');
  final toggle = find.widgetWithText(SwitchListTile, "Verrouiller l'app");

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
  }

  bool isOn(WidgetTester tester) => tester.widget<SwitchListTile>(toggle).value;

  testWidgets('sans le réglage, rien n’est demandé', (tester) async {
    await start(tester);
    await leave(tester, const Duration(hours: 2));
    expect(locked, findsNothing);
    expect(fakes.deviceAuth.asked, 0);
  });

  testWidgets('au lancement : refusé reste fermé, reconnu ouvre', (
    tester,
  ) async {
    fakes.settings.appLock = true;
    fakes.deviceAuth.outcome = DeviceAuthOutcome.refused;
    await start(tester);
    expect(fakes.deviceAuth.asked, 1);
    expect(locked, findsOneWidget);
    // Ni le doigt ni un lecteur d'écran n'atteignent l'app dessous.
    await tester.tap(find.text('Réglages'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Langue'), findsNothing);
    expect(find.bySemanticsLabel('Nouvelle conversation'), findsNothing);

    fakes.deviceAuth.outcome = DeviceAuthOutcome.granted;
    await tester.tap(locked);
    await tester.pumpAndSettle();
    expect(locked, findsNothing);
    expect(find.bySemanticsLabel('Nouvelle conversation'), findsWidgets);
  });

  testWidgets('au retour : une courte absence passe, une longue non', (
    tester,
  ) async {
    fakes.settings.appLock = true;
    await start(tester);
    expect(fakes.deviceAuth.asked, 1);
    await leave(tester, const Duration(seconds: 50));
    expect(fakes.deviceAuth.asked, 1);
    fakes.deviceAuth.outcome = DeviceAuthOutcome.refused;
    await leave(tester, const Duration(minutes: 2));
    expect(fakes.deviceAuth.asked, 2);
    expect(locked, findsOneWidget);
    // Partir et revenir vite ne l'ouvre pas.
    await leave(tester, const Duration(seconds: 1));
    expect(locked, findsOneWidget);
  });

  testWidgets('reculer l’heure du téléphone n’évite pas la question', (
    tester,
  ) async {
    fakes.settings.appLock = true;
    await start(tester);
    await leave(tester, const Duration(hours: -3));
    expect(fakes.deviceAuth.asked, 2);
  });

  testWidgets('retour ne navigue pas sous l’écran fermé', (tester) async {
    fakes.settings.appLock = true;
    await start(tester);
    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Fournisseurs d'IA"));
    await tester.pumpAndSettle();
    expect(find.byType(BackButtonIcon), findsOneWidget);
    fakes.deviceAuth.outcome = DeviceAuthOutcome.refused;
    await leave(tester, const Duration(minutes: 2));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    fakes.deviceAuth.outcome = DeviceAuthOutcome.granted;
    await tester.tap(locked);
    await tester.pumpAndSettle();
    expect(find.byType(BackButtonIcon), findsOneWidget);
    // Une fois ouverte, retour fonctionne de nouveau.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Langue'), findsOneWidget);
  });

  testWidgets('réglage : l’activer et le retirer demandent l’accord', (
    tester,
  ) async {
    await start(tester);
    await openSettings(tester);
    fakes.deviceAuth.outcome = DeviceAuthOutcome.refused;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(fakes.settings.appLock, isFalse);

    fakes.deviceAuth.outcome = DeviceAuthOutcome.granted;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(isOn(tester), isTrue);
    expect(fakes.settings.appLock, isTrue);

    fakes.deviceAuth.outcome = DeviceAuthOutcome.refused;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(isOn(tester), isTrue);
    expect(fakes.settings.appLock, isTrue);
  });

  testWidgets('téléphone sans verrouillage : expliqué, jamais enfermé', (
    tester,
  ) async {
    fakes.settings.appLock = true;
    fakes.deviceAuth.outcome = DeviceAuthOutcome.notSetUp;
    await start(tester);
    expect(locked, findsNothing);
    expect(fakes.settings.appLock, isFalse);
    await openSettings(tester);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(find.textContaining("verrouillage d'écran"), findsOneWidget);
  });

  testWidgets('réglage illisible : l’app ne s’ouvre pas', (tester) async {
    fakes.settings.appLockFailure = const DatabaseFailure();
    await start(tester);
    expect(find.text("Hubwren n'a pas pu démarrer"), findsOneWidget);
  });

  testWidgets('trop d’essais, grand texte, écran étroit', (tester) async {
    fakes.settings.appLock = true;
    fakes.deviceAuth.outcome = DeviceAuthOutcome.tooManyTries;
    await start(tester, textScale: 2, size: const Size(320, 640));
    expect(find.textContaining("Trop d'essais"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });
}
