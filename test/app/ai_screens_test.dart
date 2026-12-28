import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  late Fakes fakes;
  const key = 'sk-0123456789abcdefWXYZ';

  setUp(() => fakes = Fakes());

  void addKey({String model = 'm1'}) {
    fakes.aiProviders.rows[AiProviderType.openai] = AiProviderConfig(
      type: AiProviderType.openai,
      defaultModel: model,
    );
    fakes.secrets.values[SecretKey.aiKey('openai')] = const Secret(key);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    // Une liste ne construit pas ce qui est loin sous l'écran.
    if (find.text(text).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text(text),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..localesTestValue = const [Locale('fr')]
      ..textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(overrides: fakes.overrides, child: const HubwrenApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Réglages').last);
    await tester.pumpAndSettle();
    await tapText(tester, 'Fournisseurs d\'IA');
  }

  Future<void> openProvider(WidgetTester tester, {double textScale = 1}) async {
    await open(tester, textScale: textScale);
    await tapText(tester, 'OpenAI');
  }

  Finder field() => find.widgetWithText(TextField, 'Clé API OpenAI');

  testWidgets('ajouter une clé : masquée, enregistrée, testée', (tester) async {
    await openProvider(tester);
    final text = tester.widget<TextField>(field());
    expect(text.obscureText, true);
    expect(text.enableSuggestions, false);
    expect(text.enableIMEPersonalizedLearning, false);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Enregistrer et tester'),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(field(), key);
    await tester.pumpAndSettle();
    await tapText(tester, 'Enregistrer et tester');
    expect(find.text('Clé acceptée.'), findsOneWidget);
    expect(find.text('Clé enregistrée, finit par WXYZ'), findsOneWidget);
    expect(find.textContaining(key), findsNothing);
    expect(fakes.secrets.values.values.single, const Secret(key));
    expect(
      fakes.aiProviders.rows[AiProviderType.openai]!.lastTestedAt,
      isNotNull,
    );
  });

  testWidgets('coller, avertir sans bloquer, bloquer l’inutilisable', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? {'text': '  sk-ant-0123456789abcdef\n'}
          : null,
    );
    await openProvider(tester);
    await tapText(tester, 'Coller');
    expect(find.textContaining('ne ressemble pas'), findsOneWidget);
    await tester.enterText(field(), 'clé avec accents');
    await tester.pumpAndSettle();
    expect(find.textContaining('caractères impossibles'), findsOneWidget);
    await tapText(tester, 'Enregistrer sans tester');
    expect(fakes.secrets.values, isEmpty);
  });

  testWidgets('échecs du test : cause et conseil', (tester) async {
    addKey();
    await openProvider(tester);
    for (final (failure, hint) in [
      (const AiKeyInvalid(), 'Vérifiez que la clé est entière'),
      (const AiQuotaExceeded(), 'Vérifiez votre crédit'),
      (const NetworkOffline(), 'Vérifiez votre connexion'),
      (const ServiceUnavailable(), 'Le problème vient du fournisseur'),
    ]) {
      fakes.llm.models = Err(failure);
      await tapText(tester, 'Tester la clé');
      expect(find.textContaining(hint), findsOneWidget);
    }
    expect(fakes.aiProviders.rows[AiProviderType.openai]!.lastTestedAt, isNull);
  });

  testWidgets('arrêter le test', (tester) async {
    addKey();
    fakes.aiProviders.catalogs[AiProviderType.openai] = ModelCatalog(const [
      LlmModel(id: 'm1'),
    ], DateTime.now());
    await openProvider(tester);
    fakes.llm.waits = true;
    await tester.tap(find.text('Tester la clé'));
    await tester.pump();
    expect(find.text('Test en cours…'), findsOneWidget);
    await tester.tap(find.text('Arrêter le test'));
    await tester.pumpAndSettle();
    expect(find.text('Test en cours…'), findsNothing);
    expect(find.text('Tester la clé'), findsOneWidget);
  });

  testWidgets('choisir le modèle par défaut', (tester) async {
    addKey(model: 'vieux');
    await openProvider(tester);
    expect(
      find.textContaining('« vieux » n\'est plus proposé'),
      findsOneWidget,
    );
    await tapText(tester, 'Modèle par défaut');
    expect(find.textContaining('non garantie'), findsOneWidget);
    await tapText(tester, 'Modèle 1');
    expect(fakes.aiProviders.rows[AiProviderType.openai]!.defaultModel, 'm1');
    expect(find.text('Modèle 1'), findsOneWidget);
  });

  testWidgets('supprimer demande confirmation', (tester) async {
    addKey();
    await openProvider(tester);
    await tapText(tester, 'Supprimer la clé');
    await tapText(tester, 'Annuler');
    expect(fakes.secrets.values, hasLength(1));
    await tapText(tester, 'Supprimer la clé');
    await tapText(tester, 'Supprimer la clé');
    expect(fakes.secrets.values, isEmpty);
    expect(field(), findsOneWidget);
  });

  testWidgets('texte à 200 % : aucun débordement', (tester) async {
    addKey();
    await openProvider(tester, textScale: 2);
    await tapText(tester, 'Modèle par défaut');
    await tapText(tester, 'Modèle 2');
    await tapText(tester, 'Remplacer la clé');
    expect(field(), findsOneWidget);
  });
}
