import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';
import 'package:hubwren/features/chat/domain/conversation.dart';
import 'package:hubwren/core/l10n/l10n.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/chat/presentation/tool_call_card.dart';
import 'package:hubwren/features/permissions/domain/action_log.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/settings/domain/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/chat_world.dart';
import '../support/fakes.dart';

void main() {
  late ChatWorld world;
  setUp(() => world = ChatWorld());

  Fakes fakes() => world.fakes;

  Future<void> open(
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
      ProviderScope(overrides: fakes().overrides, child: const HubwrenApp()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> shut(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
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

  /// Des animations sans fin tournent pendant une réponse.
  Future<void> ticks(WidgetTester tester, [int count = 20]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byTooltip('Envoyer'));
    await ticks(tester);
  }

  Future<void> openChat(WidgetTester tester, {double textScale = 1}) async {
    await open(tester, textScale: textScale);
    await tapText(tester, 'Conversation sans titre');
  }

  void history(List<Message> messages, {String title = 'Courses'}) {
    for (final message in messages) {
      fakes().messages.rows[message.id] = message;
    }
    fakes().conversations.rows['c'] = fakes().conversations.rows['c']!.copyWith(
      title: title,
    );
  }

  Message message(int index, MessageRole role, String text) => Message(
    id: 'm$index',
    conversationId: 'c',
    role: role,
    createdAt: chatDay.add(Duration(minutes: index)),
    text: text,
  );

  group('liste', () {
    testWidgets('vide : premières étapes, puis clé manquante', (tester) async {
      world = ChatWorld();
      fakes().conversations.rows.clear();
      fakes().aiProviders.rows.clear();
      fakes().settings.onboarding = OnboardingStage.steps;
      await open(tester);
      expect(find.text('Ajouter une clé d\'IA'), findsOneWidget);
      await tapText(tester, 'Lancer une conversation');
      expect(find.text('Il manque une clé d\'IA'), findsOneWidget);
      await tapText(tester, 'Ajouter une clé');
      expect(find.text('Fournisseurs d\'IA'), findsOneWidget);
      expect(fakes().conversations.rows, isEmpty);
      await shut(tester);
    });

    testWidgets('créer, quitter sans écrire : rien ne reste', (tester) async {
      await open(tester);
      await tapText(tester, 'Nouvelle conversation');
      expect(fakes().conversations.rows, hasLength(2));
      final created = fakes().conversations.rows.values.last;
      expect(created.activeServerIds, {'s'});
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(fakes().conversations.rows.keys, ['c']);
      await shut(tester);
    });

    testWidgets('chercher, renommer, épingler', (tester) async {
      history([message(0, MessageRole.user, 'Acheter du pain')]);
      fakes().conversations.rows['d'] = Conversation(
        id: 'd',
        title: 'Été à Brest',
        createdAt: chatDay,
        updatedAt: chatDay,
      );
      await open(tester);
      expect(find.text('Acheter du pain'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ete');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Été à Brest'), findsOneWidget);
      expect(find.text('Courses'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.textContaining('« zzz »'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Actions pour Courses'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Renommer');
      await tester.enterText(find.byType(TextField).last, 'Marché');
      await tapText(tester, 'Enregistrer');
      expect(fakes().conversations.rows['c']!.title, 'Marché');
      await tester.tap(find.byTooltip('Actions pour Marché'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Épingler');
      expect(fakes().conversations.rows['c']!.pinned, true);
      await shut(tester);
    });

    testWidgets('supprimer puis annuler : messages remis', (tester) async {
      history([message(0, MessageRole.user, 'Acheter du pain')]);
      await open(tester);
      await tester.tap(find.byTooltip('Actions pour Courses'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Supprimer');
      expect(fakes().conversations.rows, isNotEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await tester.pumpAndSettle();
      expect(fakes().conversations.rows, isEmpty);
      expect(fakes().messages.rows, isEmpty);
      await tapText(tester, 'Annuler');
      expect(fakes().conversations.rows, hasLength(1));
      expect(fakes().messages.rows, hasLength(1));
      await shut(tester);
    });
  });

  group('fil', () {
    testWidgets('message, réponse mise en forme, titre', (tester) async {
      fakes().llm.replies = [
        says(
          '# Liste\n\n- pain\n- **lait**\n\n```sh\nls -la\n```\n\n'
          '| a | b |\n|---|---|\n| 1 | 2 |\n\n'
          'Avec <script>x</script> ![photo](https://x.example/p.png) '
          '[lien-a](https://x.example/a?b=c)',
        ),
      ];
      await openChat(tester);
      await send(tester, 'Fais une liste');
      await tester.pumpAndSettle();
      expect(find.text('Fais une liste'), findsWidgets);
      expect(find.text('Liste'), findsOneWidget);
      expect(find.text('ls -la'), findsOneWidget);
      expect(find.textContaining('<script>', findRichText: true), findsWidgets);
      expect(find.textContaining('[Image : photo]'), findsOneWidget);
      // Aucune image venue d'une réponse : seulement celles livrées avec l'app.
      expect(
        tester.widgetList<Image>(find.byType(Image)).map((i) => i.image),
        everyElement(isA<AssetImage>()),
      );
      expect(find.text('Régénérer'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      await tester.tapOnText(find.textRange.ofSubstring('lien-a'));
      await tester.pumpAndSettle();
      expect(find.text('Ouvrir ce lien ?'), findsOneWidget);
      expect(find.textContaining('https://x.example/a?b=c'), findsOneWidget);
      await tapText(tester, 'Annuler');
      await shut(tester);
    });

    testWidgets('confirmation : bouton différé, accord, carte', (tester) async {
      fakes().llm.replies = [
        calls([
          ('Notes__create_note', {'title': 'Pain\u202e'}),
        ], text: 'Je note.'),
        says('C\'est noté.'),
      ];
      await openChat(tester);
      await tester.enterText(find.byType(TextField), 'Note le pain');
      await tester.pump();
      await tester.tap(find.byTooltip('Envoyer'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        if (find.text('Autoriser une fois').evaluate().isNotEmpty) break;
      }
      final allow = find.widgetWithText(FilledButton, 'Autoriser une fois');
      expect(tester.widget<FilledButton>(allow).onPressed, isNull);
      await tester.pumpAndSettle();
      expect(find.text('Notes (notes.example)'), findsOneWidget);
      expect(find.text('Peut modifier des données'), findsWidgets);
      expect(
        tester
            .widget<SelectableText>(find.byKey(const Key('approval-arguments')))
            .data,
        contains(r'Pain\u202e'),
      );

      // Revenir en arrière ne décide rien.
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(world.client.calls, isEmpty);
      expect(find.text('Examiner la demande'), findsOneWidget);
      await tapText(tester, 'Examiner la demande');
      await tapText(tester, 'Autoriser une fois');
      await ticks(tester);
      await tester.pumpAndSettle();
      expect(world.client.calls, hasLength(1));
      expect(find.text('C\'est noté.'), findsOneWidget);
      expect(find.textContaining('Terminé'), findsOneWidget);
      await tapText(tester, 'create_note');
      expect(find.text('Résultat'), findsOneWidget);
      expect(find.text('fait'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('toujours autoriser : seconde confirmation', (tester) async {
      fakes().llm.replies = [
        calls([('Notes__echo', const {})]),
        says('ok'),
      ];
      await openChat(tester);
      await send(tester, 'x');
      await tapText(tester, 'Toujours autoriser cet outil');
      expect(fakes().toolRules.rows, isEmpty);
      await tapText(tester, 'Toujours autoriser');
      await ticks(tester);
      expect(
        fakes().toolRules.rows.values.single.decision,
        ToolDecision.alwaysAllow,
      );
      expect(world.client.calls, hasLength(1));
      await shut(tester);
    });

    testWidgets('arrêter ferme la confirmation', (tester) async {
      fakes().llm.replies = [
        calls([('Notes__echo', const {})]),
      ];
      await openChat(tester);
      await send(tester, 'x');
      expect(find.text('Autoriser une fois'), findsOneWidget);
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Arrêter'));
      await tester.pumpAndSettle();
      expect(find.text('Réponse interrompue.'), findsOneWidget);
      expect(find.text('Reprendre'), findsOneWidget);
      expect(world.client.calls, isEmpty);
      await shut(tester);
    });

    testWidgets('échec de clé : cause et chemin', (tester) async {
      fakes().llm.replies = [
        [const LlmFailed(AiKeyInvalid())],
      ];
      await openChat(tester);
      await send(tester, 'x');
      await tester.pumpAndSettle();
      expect(find.text('Clé d\'IA absente ou refusée.'), findsOneWidget);
      await tapText(tester, 'Ouvrir les réglages');
      expect(find.text('Fournisseurs d\'IA'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('brouillon gardé', (tester) async {
      await openChat(tester);
      await tester.enterText(find.byType(TextField), 'à finir');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(fakes().conversations.rows['c']!.draft, 'à finir');
      await tapText(tester, 'Conversation sans titre');
      expect(find.text('à finir'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('longue conversation : rien ne saute, retour en bas', (
      tester,
    ) async {
      history([
        for (var i = 0; i < 40; i++)
          message(
            i,
            i.isEven ? MessageRole.user : MessageRole.assistant,
            'message $i ${'mot ' * 30}',
          ),
      ]);
      fakes().llm.replies = [
        [for (var i = 0; i < 30; i++) LlmTextDelta('ligne $i\n\n')],
      ];
      await open(tester);
      await tapText(tester, 'Courses');
      await tester.enterText(find.byType(TextField), 'x');
      await tester.pump();
      await tester.tap(find.byTooltip('Envoyer'));
      await tester.pump();
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, 500));
      await tester.pump();
      final seen = find.textContaining('message 37 ');
      final before = tester.getTopLeft(seen).dy;
      await ticks(tester, 5);
      expect(find.textContaining('ligne 3'), findsNothing);
      expect(tester.getTopLeft(seen).dy, moreOrLessEquals(before, epsilon: 1));
      await tester.tap(find.byTooltip('Aller en bas'));
      await ticks(tester, 3);
      expect(find.text('ligne 29'), findsOneWidget);
      await tester.tap(find.byTooltip('Arrêter'));
      await tester.pumpAndSettle();
      await shut(tester);
    });

    testWidgets('options : serveur coupé, trop d’outils', (tester) async {
      world.client.tools = [
        for (var i = 0; i < 45; i++)
          McpTool(name: 'outil$i', inputSchema: const {}),
      ];
      await openChat(tester);
      await tapText(tester, '45 outils');
      expect(find.text('45 outils proposés au modèle.'), findsOneWidget);
      expect(find.textContaining('Avec autant d\'outils'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Aucun outil proposé au modèle.'), findsOneWidget);
      expect(fakes().conversations.rows['c']!.activeServerIds, isEmpty);
      await shut(tester);
    });

    testWidgets('carte : chaque état a son texte, résultat à plat', (
      tester,
    ) async {
      const labels = {
        ToolCallState.awaitingConfirmation: 'Attend votre accord',
        ToolCallState.running: 'En cours',
        ToolCallState.done: 'Terminé',
        ToolCallState.failed: 'Échec',
        ToolCallState.refused: 'Refusé',
        ToolCallState.blocked: 'Bloqué',
        ToolCallState.cancelled: 'Annulé',
        ToolCallState.unknown: 'Issue inconnue',
      };
      for (final MapEntry(key: state, value: label) in labels.entries) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: fakes().overrides,
            child: MaterialApp(
              locale: const Locale('fr'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ToolCallCard(
                    ToolCall(
                      id: 't',
                      serverId: 's',
                      serverName: 'Notes',
                      toolName: 'echo',
                      arguments: const {'a': 1},
                      state: state,
                      result: state == ToolCallState.done
                          ? const ToolResult('**gras** https://x.example')
                          : null,
                    ),
                    key: ValueKey(state),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining(label), findsOneWidget, reason: '$state');
        await tester.tap(find.text('echo'));
        await tester.pumpAndSettle();
        expect(find.textContaining('"a": 1'), findsOneWidget);
        if (state == ToolCallState.done) {
          expect(find.text('**gras** https://x.example'), findsOneWidget);
        }
        if (state == ToolCallState.unknown) {
          expect(find.textContaining('a pu être exécuté'), findsOneWidget);
        }
      }
      await shut(tester);
    });

    testWidgets('confirmation : rang, longs paramètres, hors ligne', (
      tester,
    ) async {
      final body = 'x' * 5000;
      fakes().llm.replies = [
        calls([
          ('Notes__create_note', {'body': body}),
          ('Notes__echo', const {'text': 'b'}),
        ]),
        says('fin'),
      ];
      await openChat(tester);
      await send(tester, 'x');
      expect(find.text('Autoriser ? (1 sur 2)'), findsOneWidget);
      expect(
        find.textContaining('caractères : faites défiler'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<SelectableText>(find.byKey(const Key('approval-arguments')))
            .data,
        contains(body),
      );
      expect(find.textContaining('l\'appel échouera'), findsNothing);
      world.client
        ..connectFailure = const ConnectionLost()
        ..emit(McpEvent.closed);
      await ticks(tester, 3);
      expect(find.textContaining('l\'appel échouera'), findsOneWidget);
      await tester.tap(find.text('Refuser'));
      await ticks(tester);
      expect(find.text('Autoriser ? (2 sur 2)'), findsOneWidget);
      await tester.tap(find.text('Refuser'));
      await ticks(tester);
      expect(find.text('fin'), findsOneWidget);
      expect(world.client.calls, isEmpty);
      await shut(tester);
    });

    testWidgets('texte à 200 % sur petit écran', (tester) async {
      fakes().llm.replies = [
        calls([
          ('Notes__create_note', {'title': 'Pain'}),
        ], text: 'Je note.'),
        says('Noté.'),
      ];
      await openChat(tester, textScale: 2);
      await send(tester, 'Note le pain');
      await tapText(tester, 'Autoriser une fois');
      await ticks(tester);
      await tester.pumpAndSettle();
      expect(world.client.calls, hasLength(1));
      await tester.tap(find.byType(ActionChip).first);
      await tester.pumpAndSettle();
      await shut(tester);
    });
  });

  group('exécution à la main', () {
    Future<void> openRun(
      WidgetTester tester, {
      String tool = 'echo',
      double textScale = 1,
    }) async {
      await open(tester, textScale: textScale);
      await tapText(tester, 'Serveurs');
      await tapText(tester, 'Notes');
      await tapText(tester, tool);
      await tapText(tester, 'Exécuter');
    }

    testWidgets('champ manquant, confirmation, résultat, journal', (
      tester,
    ) async {
      await openRun(tester);
      await tapText(tester, 'Exécuter');
      expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
      expect(fakes().actionLog.rows, isEmpty);
      await tester.enterText(find.byType(TextFormField), 'bonjour');
      await tapText(tester, 'Exécuter');
      expect(find.text('Autoriser cet outil ?'), findsOneWidget);
      await tapText(tester, 'Autoriser une fois');
      await ticks(tester, 5);
      expect(world.client.calls.single.$2, {'text': 'bonjour'});
      expect(find.text('fait'), findsOneWidget);
      expect(find.text('Relancer'), findsOneWidget);
      final entry = fakes().actionLog.rows.values.single;
      expect(entry.origin, ActionOrigin.manual);
      await shut(tester);
    });

    testWidgets('JSON : aller-retour sans perte', (tester) async {
      await openRun(tester);
      await tester.enterText(find.byType(TextFormField), 'a');
      await tapText(tester, 'Écrire en JSON');
      expect(find.textContaining('"text": "a"'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '{"text":"b","autre":1}');
      await tapText(tester, 'Revenir au formulaire');
      expect(find.textContaining('Restez en JSON'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '[1]');
      await tapText(tester, 'Exécuter');
      expect(find.textContaining('objet JSON valide'), findsOneWidget);
      expect(world.client.calls, isEmpty);
      await shut(tester);
    });

    testWidgets('annuler un appel long : issue inconnue', (tester) async {
      world.client.hangs = true;
      await openRun(tester, tool: 'Créer une note');
      await tapText(tester, 'Exécuter');
      await tester.tap(find.text('Autoriser une fois'));
      await ticks(tester, 8);
      await tester.tap(find.text('Annuler'));
      await ticks(tester, 5);
      expect(find.textContaining('Issue inconnue'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('schéma riche à 200 %', (tester) async {
      world.client.tools = [
        const McpTool(
          name: 'plan',
          inputSchema: {
            'properties': {
              'transport': {
                'enum': ['train', 'avion'],
                'description': 'Comment voyager',
              },
              'souple': {'type': 'boolean'},
              'hotel': {
                'type': 'object',
                'properties': {
                  'etoiles': {'type': 'integer'},
                },
              },
              'activites': {
                'type': 'array',
                'items': {'type': 'string'},
              },
              'libre': {
                'oneOf': [
                  {'type': 'string'},
                  {'type': 'integer'},
                ],
              },
            },
          },
        ),
      ];
      await openRun(tester, tool: 'plan', textScale: 2);
      await tapText(tester, 'Ajouter un élément');
      expect(find.byTooltip('Retirer l\'élément 1'), findsOneWidget);
      await shut(tester);
    });
  });

  group('autorisations', () {
    Future<void> openPermissions(
      WidgetTester tester, {
      double textScale = 1,
    }) async {
      await open(tester, textScale: textScale);
      await tapText(tester, 'Réglages');
      await tapText(tester, 'Autorisations');
    }

    void addRule(ToolDecision decision, {String tool = 'echo'}) =>
        fakes().toolRules.rows[('s', tool)] = ToolRule(
          serverId: 's',
          toolName: tool,
          decision: decision,
          createdAt: chatDay,
          toolFingerprint: 'ancienne',
        );
    void addEntry(
      String id,
      ToolCallState state, {
      String tool = 'echo',
      String? conversationId,
    }) => fakes().actionLog.rows[id] = ActionLogEntry(
      id: id,
      serverId: 's',
      serverName: 'Notes',
      toolName: tool,
      arguments: const {'text': 'a'},
      origin: ActionOrigin.model,
      state: state,
      startedAt: chatDay,
      conversationId: conversationId,
      result: 'réponse',
    );

    testWidgets('vide', (tester) async {
      await openPermissions(tester);
      expect(
        find.textContaining('Aucun outil n\'est toujours'),
        findsOneWidget,
      );
      await tapText(tester, 'Bloqués');
      expect(find.text('Aucun outil n\'est bloqué.'), findsOneWidget);
      await tapText(tester, 'Journal');
      expect(find.text('Aucune action pour le moment.'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('règle changée signalée, modifiée, retirée', (tester) async {
      addRule(ToolDecision.alwaysAllow);
      await openPermissions(tester);
      expect(find.textContaining('L\'outil a changé'), findsOneWidget);
      await tester.tap(find.byTooltip('Changer la règle de echo'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Toujours autoriser');
      await tester.tap(find.widgetWithText(FilledButton, 'Toujours autoriser'));
      await tester.pumpAndSettle();
      expect(find.textContaining('L\'outil a changé'), findsNothing);
      await tester.tap(find.byTooltip('Changer la règle de echo'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Bloqué');
      expect(fakes().toolRules.rows.values.single.decision, ToolDecision.block);
      await tapText(tester, 'Bloqués');
      await tapText(tester, 'Tout retirer');
      await tester.tap(find.widgetWithText(FilledButton, 'Tout retirer'));
      await tester.pumpAndSettle();
      expect(fakes().toolRules.rows, isEmpty);
      await shut(tester);
    });

    testWidgets('journal : filtre, détail, conversation', (tester) async {
      history([message(0, MessageRole.user, 'Acheter du pain')]);
      addEntry('a', ToolCallState.done, conversationId: 'c');
      addEntry('b', ToolCallState.refused, tool: 'create_note');
      await openPermissions(tester);
      await tapText(tester, 'Journal');
      expect(find.text('echo'), findsOneWidget);
      expect(find.text('create_note'), findsOneWidget);
      await tapText(tester, 'Statut');
      await tapText(tester, 'Terminé');
      expect(find.text('create_note'), findsNothing);
      await tapText(tester, 'echo');
      expect(find.text('réponse'), findsOneWidget);
      await tapText(tester, 'Ouvrir la conversation');
      expect(find.text('Acheter du pain'), findsOneWidget);
      expect(find.byTooltip('Envoyer'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('effacer et choisir la durée, à 200 %', (tester) async {
      addEntry('a', ToolCallState.done);
      await openPermissions(tester, textScale: 2);
      await tapText(tester, 'Journal');
      await tester.tap(find.byTooltip('Actions du journal'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Durée de conservation');
      await tapText(tester, '365 jours');
      expect(fakes().settings.retentionDays, 365);
      await tester.tap(find.byTooltip('Actions du journal'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Effacer le journal');
      expect(fakes().actionLog.rows, hasLength(1));
      await tapText(tester, 'Tout effacer');
      expect(fakes().actionLog.rows, isEmpty);
      expect(find.text('Aucune action pour le moment.'), findsOneWidget);
      await shut(tester);
    });
  });
}
