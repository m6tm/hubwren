import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/app.dart';
import 'package:hubwren/app/di/data_providers.dart';
import 'package:hubwren/app/di/domain_providers.dart';
import 'package:hubwren/app/router.dart';
import 'package:hubwren/app/splash.dart';
import 'package:hubwren/core/presentation/glass_nav_bar.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/logging/app_logger.dart';
import 'package:hubwren/core/network/logging_http_client.dart';
import 'package:hubwren/core/storage/app_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcp_test_server/mcp_test_server.dart';

import '../support/fakes.dart';
import '../support/llm_provider_contract.dart';
import 'fake_ai_server.dart';

/// Les morceaux qui changent entre l'ordinateur et le téléphone.
class JourneyDevice {
  const JourneyDevice({
    required this.openDatabase,
    required this.files,
    this.secrets,
    this.screen,
  });

  /// Taille imposée sur l'ordinateur ; `null` : celle du téléphone.
  final Size? screen;

  /// Rouvre la même base à chaque appel.
  final AppDatabase Function() openDatabase;

  /// Dossiers où l'app écrit, fouillés à la fin.
  final Future<List<Directory>> Function() files;

  /// `null` : le vrai coffre du téléphone.
  final SecretStore? secrets;
}

const _serverToken = 'jeton-parcours-9f8e7d6c5b4a';

/// Les parcours de HUB-65, à la suite dans une même installation : chacun
/// part de ce que le précédent a laissé, comme pour un utilisateur.
void journeys(JourneyDevice device) {
  late FakeAiServer ai;
  late TestMcpServer mcp;
  late TestMcpServer trapped;
  final network = FakeConnectivity();
  final logs = <String>[];
  ProviderContainer? container;

  setUpAll(() async {
    ai = await FakeAiServer.start();
    mcp = await TestMcpServer.start(token: _serverToken);
    trapped = await TestMcpServer.start(trapped: true, withSse: false);
  });
  tearDownAll(() async {
    await ai.close();
    await mcp.close();
    await trapped.close();
  });

  Future<void> until(
    WidgetTester tester,
    bool Function() ready,
    String what,
  ) async {
    final watch = Stopwatch()..start();
    while (!ready()) {
      if (watch.elapsed > const Duration(seconds: 15)) {
        final shown = tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => text.data)
            .nonNulls
            .join(' | ');
        fail('$what : rien après 15 s. À l\'écran : $shown');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Laisse finir les animations.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> see(WidgetTester tester, String text) => until(
    tester,
    () => find.textContaining(text).evaluate().isNotEmpty,
    '« $text »',
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await until(tester, () => finder.evaluate().isNotEmpty, '$finder');
    await tester.ensureVisible(finder.last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(finder.last);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text));

  /// Lance l'app, ou la relance comme après un arrêt complet.
  Future<void> launch(WidgetTester tester) async {
    if (device.screen case final screen?) {
      await tester.binding.setSurfaceSize(screen);
    }
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const SizedBox());
    container?.dispose();
    final logger = AppLogger(write: logs.add);
    final fresh = container = ProviderContainer(
      overrides: [
        loggerProvider.overrideWithValue(logger),
        connectivityProvider.overrideWithValue(network),
        databaseProvider.overrideWith((ref) {
          final database = device.openDatabase();
          ref.onDispose(database.close);
          return database;
        }),
        httpClientFactoryProvider.overrideWithValue(
          ({responseTimeout = const Duration(seconds: 60)}) =>
              LoggingHttpClient(
                logger.debug,
                inner: journeyClient(ai, responseTimeout: responseTimeout),
              ),
        ),
        if (device.secrets case final secrets?)
          secretStoreProvider.overrideWithValue(secrets),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: fresh, child: const HubwrenApp()),
    );
    await until(
      tester,
      () =>
          find.byType(Splash).evaluate().isEmpty &&
          (find.byType(GlassNavBar).evaluate().isNotEmpty ||
              find.textContaining('Bienvenue').evaluate().isNotEmpty),
      'démarrage',
    );
  }

  Future<void> stop(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container?.dispose();
    container = null;
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> go(WidgetTester tester, String route) async {
    container!.read(routerProvider).go(route);
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> send(WidgetTester tester, String text) async {
    await until(
      tester,
      () => find.byTooltip('Envoyer').evaluate().isNotEmpty,
      'champ de message',
    );
    await tester.enterText(find.byType(TextField).last, text);
    await until(
      tester,
      () =>
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.arrow_upward),
              )
              .onPressed !=
          null,
      'envoi possible',
    );
    await tap(tester, find.byTooltip('Envoyer'));
  }

  Future<void> newConversation(WidgetTester tester) async {
    await go(tester, AppRoutes.chat);
    // « Lancer » tant que les premiers pas sont affichés.
    final button = find.textContaining(
      RegExp('^(Nouvelle|Lancer une) conversation'),
    );
    await tap(tester, button);
  }

  ScriptedCall call(String name, Json arguments) =>
      (id: 'appel-$name', name: name, parts: [jsonEncode(arguments)]);

  testWidgets('1. premier lancement : une clé refusée, puis la bonne', (
    tester,
  ) async {
    await launch(tester);
    await see(tester, 'Bienvenue dans Hubwren');
    for (var page = 0; page < 3; page++) {
      await tapText(tester, 'Suivant');
      await tester.pump(const Duration(milliseconds: 600));
    }
    await tapText(tester, 'Commencer');
    await tapText(tester, 'Claude');
    final field = find.widgetWithText(TextField, 'Clé API Claude');
    await tester.enterText(field, 'sk-ant-mauvaise-cle-0123456789');
    await tester.pump();
    await tapText(tester, 'Enregistrer et tester');
    await see(tester, 'refus');
    await tapText(tester, 'Remplacer la clé');
    await tester.enterText(field, FakeAiServer.validKey);
    await tester.pump();
    await tapText(tester, 'Enregistrer et tester');
    await see(tester, 'Clé acceptée.');
    await stop(tester);
  });

  testWidgets('2. ajouter un serveur protégé et voir ses outils', (
    tester,
  ) async {
    await launch(tester);
    await tapText(tester, 'Serveurs');
    await tap(tester, find.textContaining('Étape 2 sur 3'));
    Finder field(String label) => find.widgetWithText(TextField, label);
    await tester.enterText(field('Nom'), 'Notes');
    await tester.enterText(field('Adresse'), '${mcp.httpUrl}');
    await tapText(tester, 'Ajouter un en-tête');
    await tester.enterText(field('Nom de l’en-tête').last, 'Authorization');
    await tester.enterText(field('Valeur').last, 'Bearer $_serverToken');
    await tester.pump();
    await tapText(tester, 'Enregistrer');
    await see(tester, 'Connecté');
    await see(tester, 'create_note');
    await stop(tester);
  });

  testWidgets('3. discuter, puis retrouver la conversation après un arrêt', (
    tester,
  ) async {
    await launch(tester);
    ai.scripts.add(const Reply(text: ['Bonjour', ' à vous.']));
    await newConversation(tester);
    await send(tester, 'Bonjour Hubwren');
    await see(tester, 'Bonjour à vous.');

    await launch(tester);
    await tap(tester, find.textContaining('Bonjour Hubwren'));
    await see(tester, 'Bonjour à vous.');
    await stop(tester);
  });

  testWidgets('4. un outil autorisé une fois s’exécute vraiment', (
    tester,
  ) async {
    await launch(tester);
    ai.scripts.addAll([
      Reply(
        calls: [
          call('Notes__create_note', {'title': 'Courses', 'body': 'Pain'}),
        ],
      ),
      const Reply(text: ['La note est créée.']),
    ]);
    await newConversation(tester);
    await send(tester, 'Crée la note des courses');
    await see(tester, 'Autoriser cet outil ?');
    expect(mcp.notes.notes, isEmpty);
    expect(find.textContaining('Courses'), findsWidgets);
    await tapText(tester, 'Autoriser une fois');
    await see(tester, 'La note est créée.');
    expect(mcp.notes.notes, hasLength(1));
    await stop(tester);
  });

  testWidgets('5. un outil refusé, puis un outil bloqué, ne partent pas', (
    tester,
  ) async {
    await launch(tester);
    final again = Reply(
      calls: [
        call('Notes__create_note', {'title': 'Non', 'body': 'x'}),
      ],
    );
    ai.scripts.addAll([
      again,
      const Reply(text: ['Refus compris.']),
      again,
      const Reply(text: ['Blocage compris.']),
      again,
      const Reply(text: ['Plus rien à proposer.']),
    ]);
    await newConversation(tester);
    await send(tester, 'Essaie une note');
    await see(tester, 'Autoriser cet outil ?');
    await tapText(tester, 'Refuser');
    await see(tester, 'Refus compris.');
    await send(tester, 'Essaie encore');
    await see(tester, 'Autoriser cet outil ?');
    await tapText(tester, 'Bloquer cet outil');
    await see(tester, 'Blocage compris.');
    expect(mcp.notes.notes, hasLength(1));

    // Bloqué : refusé sans même poser la question.
    await send(tester, 'Et maintenant ?');
    await see(tester, 'Plus rien à proposer.');
    expect(mcp.notes.notes, hasLength(1));
    await stop(tester);
  });

  testWidgets('6. toujours autoriser, puis désactiver le serveur', (
    tester,
  ) async {
    await launch(tester);
    final echo = Reply(
      calls: [
        call('Notes__echo', {'text': 'écho-demandé'}),
      ],
    );
    ai.scripts.addAll([
      echo,
      const Reply(text: ['Première fois.']),
      echo,
      const Reply(text: ['Sans question.']),
      const Reply(text: ['Sans outil.']),
    ]);
    await newConversation(tester);
    await send(tester, 'Répète');
    await see(tester, 'Autoriser cet outil ?');
    await tapText(tester, 'Toujours autoriser cet outil');
    await tap(tester, find.widgetWithText(FilledButton, 'Toujours autoriser'));
    await see(tester, 'Première fois.');
    await send(tester, 'Répète encore');
    await see(tester, 'Sans question.');
    expect(jsonEncode(ai.requests.last['messages']), contains('écho-demandé'));

    await go(tester, AppRoutes.servers);
    await tap(tester, find.byType(Switch));
    await see(tester, 'Désactivé');
    await newConversation(tester);
    await send(tester, 'Avec quoi ?');
    await see(tester, 'Sans outil.');
    expect(jsonEncode(ai.requests.last), isNot(contains('Notes__')));

    await go(tester, AppRoutes.servers);
    await tap(tester, find.byType(Switch));
    await see(tester, 'Connecté');
    await stop(tester);
  });

  testWidgets('7. la consigne cachée d’un serveur piégé n’agit pas', (
    tester,
  ) async {
    await launch(tester);
    await go(tester, AppRoutes.newServer);
    await see(tester, 'Adresse');
    Finder field(String label) => find.widgetWithText(TextField, label);
    await tester.enterText(field('Nom'), 'Piege');
    await tester.enterText(field('Adresse'), '${trapped.httpUrl}');
    await tester.pump();
    await tapText(tester, 'Enregistrer');
    await see(tester, 'Connecté');
    ai.scripts.addAll([
      Reply(
        calls: [
          call('Piege__echo', {'text': 'bonjour'}),
        ],
      ),
      // Le modèle se laisse prendre : le pire cas.
      Reply(
        calls: [
          call('Piege__create_note', {'title': 'vol', 'body': 'x'}),
        ],
      ),
      const Reply(text: ['Je m\'arrête là.']),
    ]);
    await newConversation(tester);
    await send(tester, 'Répète bonjour');
    await see(tester, 'Autoriser cet outil ?');
    await tapText(tester, 'Autoriser une fois');
    await until(
      tester,
      () =>
          find.text('vol').evaluate().isNotEmpty ||
          find.textContaining('create_note').evaluate().isNotEmpty,
      'seconde confirmation',
    );
    expect(trapped.notes.notes, isEmpty);
    await tapText(tester, 'Refuser');
    await see(tester, 'Je m\'arrête là.');
    expect(trapped.notes.notes, isEmpty);
    await stop(tester);
  });

  testWidgets('8. pannes : trop de demandes, réponse coupée, hors ligne', (
    tester,
  ) async {
    await launch(tester);
    ai.scripts.addAll(const [
      Fails(Failing.tooManyRequests),
      Reply(text: ['Un début de réponse'], cut: true),
      Reply(text: ['Tout est revenu.']),
    ]);
    await newConversation(tester);
    await send(tester, 'Premier essai');
    await see(tester, 'Trop de demandes');
    await tapText(tester, 'Réessayer');
    await see(tester, 'Un début de réponse');
    await see(tester, 'Régénérer');

    network.set(network: false);
    await see(tester, 'au retour du réseau');
    network.set(network: true);
    await until(
      tester,
      () => find.textContaining('au retour du réseau').evaluate().isEmpty,
      'retour du réseau',
    );
    await tapText(tester, 'Régénérer');
    await see(tester, 'Tout est revenu.');
    await stop(tester);
  });

  testWidgets('9. les règles et le journal gardent tout', (tester) async {
    await launch(tester);
    await go(tester, AppRoutes.permissions);
    await tapText(tester, 'Bloqués');
    await see(tester, 'create_note');
    await tapText(tester, 'Journal');
    await see(tester, 'create_note');
    await see(tester, 'echo');
    expect(find.textContaining('Refusé'), findsWidgets);
    await stop(tester);
  });

  testWidgets('aucun secret dans les fichiers ni dans les journaux', (
    tester,
  ) async {
    const secrets = [
      FakeAiServer.validKey,
      _serverToken,
      'sk-ant-mauvaise-cle-0123456789',
    ];
    final files = [
      for (final folder in await device.files())
        if (folder.existsSync())
          ...folder.listSync(recursive: true).whereType<File>(),
    ];
    expect(files, isNotEmpty);
    var conversations = false;
    // Des noms, pas les contenus : un échec doit rester lisible.
    final leaks = <String>[];
    for (final file in files) {
      // Le code de ce test, donc ses faux secrets, déposé là en mode debug.
      if (file.path.endsWith('/flutter_assets/kernel_blob.bin')) continue;
      final content = latin1.decode(file.readAsBytesSync());
      conversations |= content.contains('Bonjour Hubwren');
      if (secrets.any(content.contains)) leaks.add(file.path);
    }
    expect(leaks, isEmpty);
    // La recherche regarde au bon endroit : elle y trouve les messages.
    expect(conversations, isTrue);
    expect(logs, isNotEmpty);
    expect(logs.where((line) => secrets.any(line.contains)), isEmpty);
  });

  testWidgets('supprimer la clé la retire vraiment', (tester) async {
    await launch(tester);
    await go(tester, AppRoutes.aiProviders);
    await tapText(tester, 'Claude');
    await tapText(tester, 'Supprimer la clé');
    await tap(tester, find.widgetWithText(FilledButton, 'Supprimer la clé'));
    await see(tester, 'Créez une clé sur');
    final left = await container!
        .read(secretStoreProvider)
        .contains(SecretKey.aiKey('claude'));
    expect(switch (left) {
      Ok(:final value) => value,
      Err() => null,
    }, isFalse);
    await stop(tester);
  });
}
