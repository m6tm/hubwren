import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/domain/connection_tester.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  late Fakes fakes;

  setUp(() => fakes = Fakes());

  void addServer(String id, {bool enabled = true, bool isGateway = false}) =>
      fakes.servers.rows[id] = McpServer(
        id: id,
        name: 'Serveur $id',
        url: Uri.parse('https://$id.example/mcp'),
        enabled: enabled,
        isGateway: isGateway,
      );

  /// Un seul gros texte et un petit écran suffisent à révéler les débordements,
  /// que Flutter transforme en échec du test.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(360, 740),
    double textScale = 1,
    bool settle = true,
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
      ProviderScope(overrides: fakes.overrides, child: const HubwrenApp()),
    );
    if (settle) {
      await tester.pumpAndSettle();
      await tester.tap(find.text('Serveurs').last);
      await tester.pumpAndSettle();
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  /// Libère les minuteries du gestionnaire avant la fin du test.
  Future<void> shut(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  group('liste', () {
    testWidgets('vide : un bouton d’ajout', (tester) async {
      await open(tester);
      expect(find.text('Aucun serveur MCP pour le moment.'), findsOneWidget);
      await tapText(tester, 'Ajouter un serveur');
      expect(find.text('Enregistrer'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('état, outils, passerelle, interrupteur', (tester) async {
      addServer('a', isGateway: true);
      addServer('b', enabled: false);
      addServer('c');
      fakes.client('c').connectFailure = const AuthRequired();
      await open(tester);
      expect(
        find.text('a.example · 2 outils · via passerelle'),
        findsOneWidget,
      );
      expect(find.text('Connecté'), findsOneWidget);
      expect(find.text('Désactivé'), findsOneWidget);
      expect(find.text('Connexion à un compte requise'), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(fakes.servers.rows['a']!.enabled, false);
      expect(fakes.client('a').closed, 1);
      await shut(tester);
    });

    testWidgets('tirer pour rafraîchir', (tester) async {
      addServer('a');
      await open(tester);
      await tester.fling(find.text('Serveur a'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(fakes.client('a').listed, 2);
      await shut(tester);
    });

    testWidgets('supprimer demande confirmation', (tester) async {
      addServer('a');
      fakes.auth.signedIn.add('a');
      await open(tester);
      Future<void> ask() async {
        await tester.tap(find.byTooltip('Actions pour Serveur a'));
        await tester.pumpAndSettle();
        await tapText(tester, 'Supprimer');
        expect(find.text('Supprimer Serveur a ?'), findsOneWidget);
      }

      await ask();
      await tapText(tester, 'Annuler');
      expect(fakes.servers.rows, hasLength(1));
      await ask();
      await tapText(tester, 'Supprimer');
      expect(fakes.servers.rows, isEmpty);
      expect(fakes.auth.signedIn, isEmpty);
      expect(find.text('Aucun serveur MCP pour le moment.'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('grand texte, écran étroit', (tester) async {
      addServer('a', isGateway: true);
      addServer('b');
      fakes.client('b').connectFailure = const AuthRequired();
      await open(tester, size: const Size(320, 640), textScale: 2);
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Serveur a');
      expect(tester.takeException(), isNull);
      await shut(tester);
    });
  });

  group('fiche', () {
    testWidgets('ajout : erreurs claires, puis enregistrement', (tester) async {
      await open(tester);
      await tapText(tester, 'Ajouter un serveur');
      await tapText(tester, 'Enregistrer');
      expect(find.text('Donnez un nom à ce serveur.'), findsOneWidget);
      await tester.enterText(field('Nom'), 'Notes');
      await tester.enterText(field('Adresse'), 'http://notes.example/mcp');
      await tester.pumpAndSettle();
      expect(find.textContaining("http:// n'est accepté que"), findsOneWidget);
      await tester.enterText(field('Adresse'), 'https://notes.example/mcp');
      await tapText(tester, 'Ajouter un en-tête');
      await tester.ensureVisible(field('Valeur'));
      await tester.enterText(field('Nom de l’en-tête'), 'Authorization');
      await tester.enterText(field('Valeur'), 'Bearer secret-123');
      await tester.pumpAndSettle();
      TextField value() => tester.widget(field('Valeur'));
      expect(value().obscureText, true);
      await tester.tap(find.byTooltip('Afficher la valeur'));
      await tester.pumpAndSettle();
      expect(value().obscureText, false);
      await tapText(tester, 'Enregistrer');

      final saved = fakes.servers.rows.values.single;
      expect(saved.name, 'Notes');
      expect(saved.headers, isEmpty);
      expect(saved.secretHeaders, {'Authorization'});
      expect(
        fakes.secrets.values[SecretKey.header(saved.id, 'Authorization')]!
            .reveal(),
        'Bearer secret-123',
      );
      // La page du serveur s'ouvre, déjà connectée.
      expect(find.text('Connecté'), findsOneWidget);
      expect(find.text('echo'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('modifier : secret gardé et jamais affiché', (tester) async {
      addServer('a');
      fakes.servers.rows['a'] = fakes.servers.rows['a']!.copyWith(
        secretHeaders: {'X-Api-Key'},
      );
      final key = SecretKey.header('a', 'X-Api-Key');
      await fakes.secrets.write(key, const Secret('clé-privée'));
      addServer('b');
      await open(tester);
      await tester.tap(find.byTooltip('Actions pour Serveur a'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Modifier');
      expect(find.textContaining('clé-privée'), findsNothing);
      expect(
        find.text('Enregistrée. Laisser vide pour la garder.'),
        findsOneWidget,
      );
      await tester.ensureVisible(field('Adresse'));
      await tester.enterText(field('Adresse'), 'https://b.example/mcp');
      await tester.pumpAndSettle();
      expect(
        find.text('« Serveur b » utilise déjà cette adresse.'),
        findsOneWidget,
      );
      await tapText(tester, 'Enregistrer');
      expect('${fakes.servers.rows['a']!.url}', 'https://b.example/mcp');
      expect(fakes.secrets.values[key]!.reveal(), 'clé-privée');
      await shut(tester);
    });

    testWidgets('quitter une saisie demande confirmation', (tester) async {
      await open(tester);
      await tapText(tester, 'Ajouter un serveur');
      await tester.enterText(field('Nom'), 'Notes');
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Abandonner les modifications ?'), findsOneWidget);
      await tapText(tester, 'Continuer la saisie');
      expect(find.text('Enregistrer'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapText(tester, 'Abandonner');
      expect(find.text('Aucun serveur MCP pour le moment.'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('passerelle : aide, et indice si l’adresse est fausse', (
      tester,
    ) async {
      fakes.tester.events = const [
        TestStarted(TestStep.address),
        TestStarted(TestStep.network),
        TestStarted(TestStep.protocol),
        TestFailed(TestStep.protocol, McpTransportUnknown()),
      ];
      await open(tester);
      await tapText(tester, 'Ajouter un serveur');
      await tester.enterText(field('Adresse'), 'http://192.168.1.10:8000');
      expect(find.text("Qu'est-ce qu'une passerelle ?"), findsNothing);
      await tapText(tester, 'Via une passerelle');
      expect(find.text("Qu'est-ce qu'une passerelle ?"), findsOneWidget);
      // Le nom n'est pas nécessaire pour tester.
      await tapText(tester, 'Tester la connexion');
      expect(find.text('Dialogue MCP'), findsOneWidget);
      expect(
        find.textContaining("Est-ce bien l'adresse de la passerelle"),
        findsOneWidget,
      );
      expect(fakes.servers.rows, isEmpty);
      await shut(tester);
    });

    testWidgets('test réussi : résumé', (tester) async {
      fakes.tester.events = const [
        TestStarted(TestStep.address),
        TestSucceeded(
          server: McpServerInfo(
            name: 'notes',
            version: '2.1',
            protocolVersion: '2025-11-25',
            capabilities: {},
            transport: McpTransport.sse,
          ),
          tools: 3,
          resources: 0,
          prompts: 1,
        ),
      ];
      await open(tester);
      await tapText(tester, 'Ajouter un serveur');
      await tester.enterText(field('Adresse'), 'https://a.example/sse');
      await tester.pumpAndSettle();
      await tapText(tester, 'Tester la connexion');
      expect(find.text('notes 2.1 répond'), findsOneWidget);
      expect(
        find.text('HTTP+SSE (ancien) · 3 outils · aucune ressource · 1 prompt'),
        findsOneWidget,
      );
      await shut(tester);
    });

    testWidgets('grand texte, écran étroit', (tester) async {
      await open(tester, size: const Size(320, 640), textScale: 2);
      await tapText(tester, 'Ajouter un serveur');
      await tapText(tester, 'Via une passerelle');
      await tapText(tester, 'Ajouter un en-tête');
      await tapText(tester, 'Connexion OAuth avancée');
      expect(tester.takeException(), isNull);
      await shut(tester);
    });
  });

  group('page d’un serveur', () {
    Future<void> detail(WidgetTester tester) async {
      await open(tester);
      await tapText(tester, 'Serveur a');
    }

    testWidgets('outils : recherche, règle, paramètres', (tester) async {
      addServer('a');
      await fakes.toolRules.save(
        ToolRule(
          serverId: 'a',
          toolName: 'create_note',
          decision: ToolDecision.block,
          createdAt: DateTime.utc(2026),
        ),
      );
      await detail(tester);
      expect(find.text('faux 1, protocole 2026-07-28'), findsOneWidget);
      expect(find.text('Lecture seule'), findsOneWidget);
      expect(find.text('Peut modifier des données'), findsOneWidget);
      expect(find.text('Bloqué'), findsOneWidget);
      expect(find.text('Demander'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'NOTE');
      await tester.pumpAndSettle();
      expect(find.text('echo'), findsNothing);
      await tester.enterText(find.byType(TextField), 'rien de tel');
      await tester.pumpAndSettle();
      expect(find.text('Aucun outil ne correspond.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      await tapText(tester, 'echo');
      expect(find.text('string · obligatoire'), findsOneWidget);
      expect(find.text('Texte à renvoyer'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('un schéma absurde ne casse pas l’écran', (tester) async {
      addServer('a');
      fakes.client('a').tools = const [
        McpTool(
          name: 'bizarre',
          description: '**gras** <b>html</b>',
          inputSchema: {
            'properties': {
              'a': 3,
              'b': {
                'type': ['string', 'null'],
                'enum': [1, null],
                'description': 5,
              },
              'c': {
                'type': 'array',
                'items': {'type': 'integer'},
              },
            },
            'required': 'a',
          },
        ),
      ];
      await detail(tester);
      // Affiché tel quel : le contenu du serveur n'est jamais interprété.
      expect(find.text('**gras** <b>html</b>'), findsOneWidget);
      await tapText(tester, 'bizarre');
      expect(find.text('string | null'), findsOneWidget);
      expect(find.text('array<integer>'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('ressources : lire, copier, binaire, long', (tester) async {
      final copied = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copied.add(call.arguments);
          return null;
        },
      );
      addServer('a');
      await detail(tester);
      await tapText(tester, 'Ressources');
      await tester.tap(find.byTooltip("Copier l'adresse"));
      await tester.pumpAndSettle();
      expect(copied, [
        {'text': 'test://welcome'},
      ]);
      await tapText(tester, 'Bienvenue');
      expect(find.text('Bonjour'), findsOneWidget);
      // Le bouton retour d'Android ferme la page, pas l'onglet.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      fakes.client('a').content = Ok([
        const McpResourceContent(uri: 'a', binarySize: 2048),
        McpResourceContent(uri: 'b', text: 'ligne\n' * 100000),
      ]);
      await tapText(tester, 'Bienvenue');
      expect(find.textContaining('Contenu binaire, 2 Kio'), findsOneWidget);
      expect(find.textContaining('seul le début est affiché'), findsOneWidget);
      // Seuls les morceaux proches de l'écran sont construits.
      expect(
        tester.widgetList(find.byType(SelectableText)).length,
        lessThan(5),
      );
      await shut(tester);
    });

    testWidgets('prompts : argument obligatoire, puis résultat', (
      tester,
    ) async {
      addServer('a');
      await detail(tester);
      await tapText(tester, 'Prompts');
      await tapText(tester, 'summarize');
      await tapText(tester, 'Générer');
      expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'MCP');
      await tapText(tester, 'Générer');
      expect(find.text('Résume : {topic: MCP}'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('sans ressources ni prompts : onglets vides', (tester) async {
      addServer('a');
      fakes.client('a')
        ..resources = null
        ..prompts = null
        ..tools = const [];
      await detail(tester);
      expect(find.text('Ce serveur ne propose aucun outil.'), findsOneWidget);
      await tapText(tester, 'Ressources');
      expect(
        find.text('Ce serveur ne propose aucune ressource.'),
        findsOneWidget,
      );
      await shut(tester);
    });

    testWidgets('hors ligne : dernier contenu connu, puis retour', (
      tester,
    ) async {
      addServer('a');
      await detail(tester);
      final client = fakes.client('a')
        ..connectFailure = const HostUnreachable()
        ..emit(McpEvent.closed);
      await tester.pumpAndSettle();
      expect(find.text('Hors ligne, nouvel essai prévu'), findsOneWidget);
      expect(find.textContaining('Dernier contenu connu'), findsOneWidget);
      expect(find.text('echo'), findsOneWidget);
      client.connectFailure = null;
      await tapText(tester, 'Réessayer');
      expect(find.text('Connecté'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('app en arrière-plan : contrôles arrêtés', (tester) async {
      addServer('a');
      await detail(tester);
      final client = fakes.client('a');
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(minutes: 10));
      expect(client.listed, 1);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(minutes: 2));
      expect(client.listed, greaterThan(1));
      await shut(tester);
    });
  });

  group('connexion d’un compte', () {
    Future<void> locked(WidgetTester tester) async {
      addServer('a');
      fakes.client('a').connectFailure = const AuthRequired();
      await open(tester);
      await tapText(tester, 'Serveur a');
      expect(find.text('Se connecter'), findsOneWidget);
    }

    testWidgets('autre site : accepté explicitement, puis connecté', (
      tester,
    ) async {
      fakes.auth.answers.add(const Err(OAuthHostUntrusted('auth.example')));
      await locked(tester);
      fakes.client('a').connectFailure = null;
      await tapText(tester, 'Se connecter');
      expect(find.text('Se connecter par auth.example ?'), findsOneWidget);
      await tapText(tester, 'Continuer');
      expect(fakes.auth.attempts, [
        <String>{},
        {'auth.example'},
      ]);
      expect(find.text('Connecté'), findsOneWidget);
      expect(find.text('Se déconnecter'), findsOneWidget);
      fakes.client('a').connectFailure = const AuthRequired();
      await tapText(tester, 'Se déconnecter');
      expect(fakes.auth.signedIn, isEmpty);
      expect(find.text('Se connecter'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('refus du site : rien n’est tenté', (tester) async {
      fakes.auth.answers.add(const Err(OAuthHostUntrusted('auth.example')));
      await locked(tester);
      await tapText(tester, 'Se connecter');
      await tapText(tester, 'Annuler');
      expect(fakes.auth.attempts, hasLength(1));
      expect(find.text('Se connecter'), findsOneWidget);
      await shut(tester);
    });

    testWidgets('attente annulable', (tester) async {
      fakes.auth.waits = true;
      await locked(tester);
      await tapText(tester, 'Se connecter');
      expect(find.text('Connexion dans le navigateur'), findsOneWidget);
      await tapText(tester, 'Annuler');
      expect(find.text('Connexion dans le navigateur'), findsNothing);
      expect(find.text('Se connecter'), findsOneWidget);
      await shut(tester);
    });
  });
}
