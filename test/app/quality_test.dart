import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/app/router.dart';
import 'package:hubwren/core/presentation/art.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/chat/presentation/conversation_options.dart';
import 'package:hubwren/features/chat/presentation/conversation_screen.dart';
import 'package:hubwren/features/permissions/domain/action_log.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/settings/domain/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/chat_world.dart';

/// Tous les écrans principaux : lisibles à 200 % dans les deux langues, et
/// conformes aux règles d'accessibilité en clair et en sombre.
void main() {
  late ChatWorld world;

  void fill() {
    world = ChatWorld();
    final fakes = world.fakes;
    fakes.conversations.rows['c'] = fakes.conversations.rows['c']!.copyWith(
      title: 'Une conversation au titre plutôt long pour un téléphone',
      pinned: true,
    );
    fakes.messages.rows['m1'] = Message(
      id: 'm1',
      conversationId: 'c',
      role: MessageRole.user,
      createdAt: chatDay,
      text: 'Ajoute du pain à ma liste de courses, et dis-moi le total.',
    );
    fakes.messages.rows['m2'] = Message(
      id: 'm2',
      conversationId: 'c',
      role: MessageRole.assistant,
      createdAt: chatDay.add(const Duration(seconds: 1)),
      text:
          'Voici le [détail](https://exemple.fr) :\n\n'
          '| Article | Prix |\n|---|---|\n| Pain | 1,20 € |\n\n'
          '```\ncat courses.md\n```\n\n1. Pain\n2. Lait',
      toolCalls: const [
        ToolCall(
          id: 't',
          serverId: 's',
          serverName: 'Notes',
          toolName: 'create_note',
          arguments: {'title': 'Courses'},
          state: ToolCallState.done,
          result: ToolResult('Note créée'),
        ),
      ],
    );
    fakes.toolRules.rows[('s', 'echo')] = ToolRule(
      serverId: 's',
      toolName: 'echo',
      decision: ToolDecision.alwaysAllow,
      createdAt: chatDay,
      toolFingerprint: 'x',
    );
    fakes.actionLog.rows['a'] = ActionLogEntry(
      id: 'a',
      serverId: 's',
      serverName: 'Notes',
      toolName: 'create_note',
      arguments: const {'title': 'Courses'},
      origin: ActionOrigin.model,
      state: ToolCallState.done,
      startedAt: chatDay,
    );
  }

  setUp(fill);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    String language = 'fr',
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..localesTestValue = [Locale(language)]
      ..platformBrightnessTestValue = brightness
      ..textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: world.fakes.overrides,
        child: const HubwrenApp(),
      ),
    );
    // L'écran de démarrage, puis l'app.
    await settle(tester);
    await settle(tester);
  }

  Future<void> shut(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  BuildContext at(WidgetTester tester, Type type) =>
      tester.element(find.byType(type).last);

  /// Passe sur chaque écran et appelle [visit] une fois affiché.
  Future<void> tour(
    WidgetTester tester,
    Future<void> Function(String screen) visit,
  ) async {
    final container = ProviderScope.containerOf(at(tester, HubwrenApp));
    for (final route in [
      AppRoutes.welcome,
      AppRoutes.chat,
      AppRoutes.conversation('c'),
      AppRoutes.servers,
      AppRoutes.newServer,
      AppRoutes.server('s'),
      AppRoutes.editServer('s'),
      AppRoutes.settings,
      AppRoutes.aiProviders,
      AppRoutes.aiProvider(AiProviderType.claude),
      AppRoutes.aiProvider(AiProviderType.gemini),
      AppRoutes.permissions,
    ]) {
      container.read(routerProvider).go(route);
      await settle(tester);
      await visit(route);
      if (route != AppRoutes.welcome) continue;
      for (var page = 2; page <= 4; page++) {
        await tester.tap(find.byType(FilledButton));
        await settle(tester);
        await visit('$route, page $page');
      }
    }
    for (final tab in [1, 2]) {
      await tester.ensureVisible(find.byType(Tab).at(tab));
      await tester.tap(find.byType(Tab).at(tab), warnIfMissed: false);
      await settle(tester);
      await visit('${AppRoutes.permissions}, onglet $tab');
    }
    container.read(routerProvider).go(AppRoutes.conversation('c'));
    await settle(tester);
    showConversationOptions(at(tester, ConversationScreen), 'c').ignore();
    await settle(tester);
    await visit('options');
    await tester.binding.handlePopRoute();
    await settle(tester);

    // La confirmation d'un outil.
    world.fakes.llm.replies = [
      calls([
        ('Notes__create_note', {'title': 'Courses', 'body': 'Pain'}),
      ]),
      says('fin'),
    ];
    await tester.enterText(find.byType(TextField), 'encore');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await settle(tester);
    await visit('confirmation');
    await tester.scrollUntilVisible(
      find.byKey(const Key('approval-arguments')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await visit('confirmation');
  }

  for (final language in ['fr', 'en']) {
    testWidgets('aucun débordement à 200 %, $language', (tester) async {
      await open(tester, language: language, textScale: 2);
      // Un débordement fait échouer le test de lui-même ; on le nomme ici.
      await tour(tester, (screen) async {
        expect(tester.takeException(), isNull, reason: screen);
      });
      await shut(tester);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('cibles, noms et contrastes, ${brightness.name}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester, brightness: brightness);
      final problems = <String>[];
      await tour(tester, (screen) async {
        for (final guideline in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final result = await guideline.evaluate(tester);
          if (!result.passed) problems.add('$screen : ${result.reason}');
        }
      });
      expect(problems, isEmpty, reason: problems.join('\n'));
      semantics.dispose();
      await shut(tester);
    });
  }

  group('hors ligne', () {
    testWidgets('bandeau, envoi bloqué, historique lisible, puis retour', (
      tester,
    ) async {
      await open(tester);
      final container = ProviderScope.containerOf(at(tester, HubwrenApp));
      container.read(routerProvider).go(AppRoutes.conversation('c'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'bonjour');
      await tester.pump();
      bool canSend() =>
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.arrow_upward),
              )
              .onPressed !=
          null;
      expect(canSend(), isTrue);
      final connections = world.client.connections.length;

      world.fakes.connectivity.set(network: false);
      await settle(tester);
      expect(canSend(), isFalse);
      expect(find.textContaining('au retour du réseau'), findsOneWidget);
      expect(find.textContaining('Ajoute du pain'), findsOneWidget);
      expect(find.text('bonjour'), findsOneWidget);
      container.read(routerProvider).go(AppRoutes.servers);
      await settle(tester);
      expect(find.textContaining('Hors ligne. Vos conv'), findsOneWidget);
      expect(find.text('Hors ligne'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(WorkingBird), findsNothing);

      world.fakes.connectivity.set(network: true);
      await settle(tester);
      expect(find.textContaining('Hors ligne'), findsNothing);
      expect(find.text('Connecté'), findsOneWidget);
      expect(world.client.connections.length, connections + 1);
      await shut(tester);
    });

    testWidgets('dès le démarrage : aucun écran ne tourne sans fin', (
      tester,
    ) async {
      world.fakes.connectivity.network = false;
      await open(tester);
      await settle(tester);
      final container = ProviderScope.containerOf(at(tester, HubwrenApp));
      for (final route in [
        AppRoutes.chat,
        AppRoutes.conversation('c'),
        AppRoutes.servers,
        AppRoutes.server('s'),
        AppRoutes.aiProvider(AiProviderType.claude),
        AppRoutes.permissions,
      ]) {
        container.read(routerProvider).go(route);
        await settle(tester);
        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
          reason: route,
        );
        expect(find.byType(WorkingBird), findsNothing, reason: route);
      }
      await shut(tester);
    });
  });

  group('premiers pas', () {
    setUp(() {
      world.fakes.conversations.rows.clear();
      world.fakes.messages.rows.clear();
      world.fakes.settings.onboarding = OnboardingStage.welcome;
    });

    testWidgets('accueil, étapes dans l’ordre, puis plus rien', (tester) async {
      final server = world.fakes.servers.rows.remove('s')!;
      final key = world.fakes.aiProviders.rows.remove(AiProviderType.claude)!;
      await open(tester);
      expect(find.text('Bienvenue dans Hubwren'), findsOneWidget);
      for (var page = 0; page < 3; page++) {
        await tester.tap(find.text('Suivant'));
        await settle(tester);
      }
      await tester.tap(find.text('Commencer'));
      await settle(tester);
      expect(find.text('Fournisseurs d\'IA'), findsOneWidget);
      expect(world.fakes.settings.onboarding, OnboardingStage.steps);

      await world.fakes.aiProviders.save(key);
      await settle(tester);
      await tester.tap(find.textContaining('Étape 2 sur 3'));
      await settle(tester);
      expect(find.text('Où trouver une adresse ?'), findsOneWidget);

      await world.fakes.servers.save(server);
      await settle(tester);
      world.fakes.llm.replies = [says('salut')];
      await tester.tap(find.textContaining('Étape 3 sur 3'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'bonjour');
      await tester.pump();
      await tester.tap(find.byTooltip('Envoyer'));
      await settle(tester);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(world.fakes.settings.onboarding, OnboardingStage.done);
      expect(find.textContaining('Étape'), findsNothing);
      await shut(tester);
    });

    testWidgets('plus tard, masquer, puis revoir', (tester) async {
      await open(tester);
      await tester.tap(find.text('Plus tard'));
      await settle(tester);
      expect(find.text('Premiers pas'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Fait')), findsNWidgets(2));
      await tester.scrollUntilVisible(
        find.text('Masquer les premiers pas'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masquer les premiers pas'));
      await settle(tester);
      expect(find.text('Premiers pas'), findsNothing);
      expect(world.fakes.settings.onboarding, OnboardingStage.done);
      await shut(tester);

      await open(tester);
      expect(find.text('Bienvenue dans Hubwren'), findsNothing);
      await tester.tap(find.text('Réglages'));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('Revoir les premiers pas'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('Revoir les premiers pas'));
      await settle(tester);
      await tester.tap(find.text('Revoir les premiers pas'));
      await settle(tester);
      expect(find.text('Bienvenue dans Hubwren'), findsOneWidget);
      await shut(tester);
    });
  });

  testWidgets('clés perdues après une restauration : l’app le dit', (
    tester,
  ) async {
    world.fakes.secrets.values.clear();
    world.fakes.servers.rows['s'] = world.fakes.servers.rows['s']!.copyWith(
      secretHeaders: {'Authorization'},
    );
    await open(tester);
    final container = ProviderScope.containerOf(at(tester, HubwrenApp));
    container.read(routerProvider).go(AppRoutes.conversation('c'));
    await settle(tester);
    expect(find.textContaining('Ajoute du pain'), findsOneWidget);
    expect(find.textContaining('Ajoutez une clé Claude'), findsOneWidget);
    container
        .read(routerProvider)
        .go(AppRoutes.aiProvider(AiProviderType.claude));
    await settle(tester);
    expect(find.textContaining('Créez une clé sur'), findsOneWidget);
    container.read(routerProvider).go(AppRoutes.server('s'));
    await settle(tester);
    expect(find.textContaining('Saisissez-la à nouveau'), findsWidgets);
    expect(world.client.connections, isEmpty);
    await shut(tester);
  });
}
