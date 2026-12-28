import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/l10n/l10n.dart';
import 'package:hubwren/features/servers/data/oauth/loopback_authorizer.dart';
import 'package:hubwren/prototype/prototype_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mcp_test_server/mcp_test_server.dart';

void main() {
  // Horloge réelle : l'écran dialogue pour de vrai avec le serveur de test.
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('se connecte, liste les outils et en appelle un', (tester) async {
    HttpOverrides.global = null;

    final list = find.byType(Scrollable).first;
    Future<void> tap(Finder finder) async {
      await tester.scrollUntilVisible(finder, 100, scrollable: list);
      await tester.pumpAndSettle();
      await tester.tap(finder);
    }

    Future<void> until(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      final shown = tester.widgetList<SelectableText>(
        find.byType(SelectableText),
      );
      expect(finder, findsWidgets, reason: '${shown.map((t) => t.data)}');
    }

    final server = await TestMcpServer.start();
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PrototypeScreen(),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Adresse du serveur'),
      '${server.httpUrl}',
    );
    await tap(find.text('Se connecter'));
    await until(find.text('Outils (6)'));
    expect(find.textContaining('protocole 2026-07-28'), findsOneWidget);

    await tap(find.text('echo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Texte à renvoyer'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Paramètres (JSON)'),
      jsonEncode({'text': 'coucou'}),
    );
    await tap(find.text("Appeler l'outil"));
    await until(find.textContaining('"text": "coucou"\n'));

    await tester.pumpWidget(const SizedBox());
    await server.close();
  });

  test('retour OAuth sur l’adresse locale', () async {
    late Uri redirect;
    final authorizer = LoopbackAuthorizer(
      doneMessage: () => 'Merci',
      open: (_) async {
        final client = HttpClient();
        for (final (url, status) in [
          (redirect.replace(path: '/favicon.ico'), 404),
          (redirect.replace(query: 'code=c&state=s'), 200),
        ]) {
          // Sans attendre : la réponse vient après l'ouverture du navigateur.
          unawaited(
            client.getUrl(url).then((r) => r.close()).then((response) {
              expect(response.statusCode, status);
            }),
          );
        }
        return true;
      },
    );
    redirect = await authorizer.prepareRedirect();
    expect(redirect.host, '127.0.0.1');
    final callback = await authorizer.authorize(Uri.parse('https://x.example'));
    expect(callback.queryParameters, {'code': 'c', 'state': 's'});
  });
}
