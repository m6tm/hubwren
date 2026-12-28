import 'dart:async';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';
import 'package:hubwren/features/servers/domain/server_manager.dart';
import 'package:hubwren/features/servers/domain/server_session.dart';

import '../support/fakes.dart';

void main() {
  late Fakes fakes;
  late ServerManager manager;

  McpServer server(String id, {bool enabled = true}) => McpServer(
    id: id,
    name: id,
    url: Uri.parse('https://$id.example/mcp'),
    enabled: enabled,
  );

  /// Lance [body] avec une horloge simulée et le serveur `s` enregistré.
  void run(void Function(FakeAsync async, FakeMcpClient client) body) =>
      fakeAsync((async) {
        fakes = Fakes();
        fakes.servers.rows['s'] = server('s');
        manager = ServerManager(
          servers: fakes.servers,
          secrets: fakes.secrets,
          connectivity: fakes.connectivity,
          createClient: fakes.client,
          random: Random(1),
          now: () => DateTime.utc(2026).add(async.elapsed),
        );
        body(async, fakes.client('s'));
        unawaited(manager.close());
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty, reason: 'minuteries oubliées');
      });

  ServerSession session([String id = 's']) =>
      manager.current.singleWhere((s) => s.server.id == id);

  test('ouvre les serveurs activés, et eux seuls', () {
    run((async, client) {
      fakes.servers.rows['off'] = server('off', enabled: false);
      manager.start();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connected);
      expect(session().catalog!.tools, hasLength(2));
      expect(session('off').phase, SessionPhase.disabled);
      expect(fakes.client('off').connections, isEmpty);
      expect(fakes.servers.rows['s']!.status, ServerStatus.connected);
      expect(
        fakes.servers.rows['s']!.detectedTransport,
        McpTransport.streamableHttp,
      );
      expect(fakes.servers.catalogs['s'], session().catalog);
      // Enregistrer l'état ne relance pas la connexion.
      expect(client.connections, hasLength(1));
    });
  });

  test('secrets joints à la connexion ; absents du coffre : échec', () {
    run((async, client) {
      fakes.servers.rows['s'] = server('s')
          .copyWith(headers: {'X-Lang': 'fr'}, secretHeaders: {'X-Api-Key'});
      fakes.secrets.values[SecretKey.header('s', 'X-Api-Key')] = const Secret(
        'clé',
      );
      manager.start();
      async.flushMicrotasks();
      expect(client.connections.single.headers, {
        'X-Lang': 'fr',
        'X-Api-Key': 'clé',
      });
      fakes.secrets.values.clear();
      unawaited(manager.reconnect('s'));
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.error);
      expect(session().failure, isA<VaultUnreadable>());
    });
  });

  test('désactiver ferme, réactiver rouvre, supprimer oublie', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      fakes.servers.setEnabled('s', enabled: false);
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.disabled);
      expect(client.closed, 1);
      async.elapse(const Duration(hours: 1));
      expect(client.connections, hasLength(1));
      fakes.servers.setEnabled('s', enabled: true);
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connected);
      fakes.servers.delete('s');
      async.flushMicrotasks();
      expect(manager.current, isEmpty);
      expect(client.closed, 2);
    });
  });

  test('désactiver pendant une connexion : la réponse tardive est ignorée', () {
    run((async, client) {
      client.gate = Completer();
      manager.start();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connecting);
      fakes.servers.setEnabled('s', enabled: false);
      async.flushMicrotasks();
      client.gate!.complete();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.disabled);
    });
  });

  test('injoignable : essais espacés, plafonnés, puis arrêt', () {
    run((async, client) {
      client.connectFailure = const HostUnreachable();
      final times = <Duration>[];
      manager.start();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.offline);
      expect(session().willRetry, true);
      for (var i = 0; i < 60 * 60; i++) {
        final before = client.connections.length;
        async.elapse(const Duration(seconds: 1));
        if (client.connections.length > before) times.add(async.elapsed);
      }
      expect(times, hasLength(ServerManager.maxAttempts));
      final gaps = [
        for (var i = 1; i < times.length; i++) times[i] - times[i - 1],
      ];
      for (final gap in gaps) {
        expect(
          gap,
          lessThanOrEqualTo(
            ServerManager.maxDelay + const Duration(seconds: 1),
          ),
        );
      }
      expect(gaps.last, greaterThan(gaps.first));
      expect(session().willRetry, false);
      expect(session().phase, SessionPhase.offline);
      // Le bouton « Réessayer » repart de zéro.
      client.connectFailure = null;
      unawaited(manager.reconnect('s'));
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connected);
    });
  });

  test('coupure : reconnexion immédiate, contenu gardé à l’écran', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      client.gate = Completer();
      client.emit(McpEvent.closed);
      expect(session().phase, SessionPhase.offline);
      expect(session().catalog, isNotNull);
      async.elapse(Duration.zero);
      expect(session().phase, SessionPhase.connecting);
      client.gate!.complete();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connected);
    });
  });

  test('serveur redémarré : session perdue, puis recréée', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      client.listFailure = const HttpFailure(404);
      unawaited(manager.refresh('s'));
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.error);
      client.listFailure = null;
      async.elapse(Duration.zero);
      expect(session().phase, SessionPhase.connected);
      expect(client.connections, hasLength(2));
    });
  });

  test('sans réseau : aucun essai, puis reprise à son retour', () {
    run((async, client) {
      fakes.connectivity.network = false;
      manager.start();
      async.elapse(const Duration(hours: 1));
      expect(client.connections, isEmpty);
      expect(session().phase, SessionPhase.offline);
      expect(session().failure, isA<NetworkOffline>());
      fakes.connectivity.set(network: true);
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connected);
    });
  });

  test('authentification ou protocole : aucun essai automatique', () {
    for (final (failure, phase) in [
      (const AuthRequired(), SessionPhase.authRequired),
      (const McpTransportUnknown(), SessionPhase.error),
      (const AccessDenied(), SessionPhase.error),
    ]) {
      run((async, client) {
        client.connectFailure = failure;
        manager.start();
        async.elapse(const Duration(hours: 1));
        expect(session().phase, phase);
        expect(client.connections, hasLength(1));
      });
    }
  });

  test('arrière-plan : au repos ; retour : vérifié si périmé', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      manager.pause();
      async.elapse(const Duration(minutes: 10));
      expect(client.listed, 1);
      manager.resume();
      async.flushMicrotasks();
      expect(client.listed, 2);
      manager
        ..pause()
        ..resume();
      async.flushMicrotasks();
      expect(client.listed, 2, reason: 'encore frais');
      // Tombé pendant l'absence.
      client.connectFailure = const HostUnreachable();
      client.listFailure = const ConnectionLost();
      unawaited(manager.refresh('s'));
      async.elapse(Duration.zero);
      manager.pause();
      final before = client.connections.length;
      async.elapse(const Duration(hours: 1));
      expect(client.connections, hasLength(before));
      client
        ..connectFailure = null
        ..listFailure = null;
      manager.resume();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.connected);
    });
  });

  test('à l’écran : contrôle régulier, qui voit un serveur arrêté', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      client
        ..listFailure = const HostUnreachable()
        ..connectFailure = const HostUnreachable();
      async.elapse(ServerManager.checkInterval);
      expect(session().phase, SessionPhase.offline);
    });
  });

  test('annonce d’un changement : un seul rechargement', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      client.tools = const [McpTool(name: 'seul', inputSchema: {})];
      for (var i = 0; i < 5; i++) {
        client.emit(McpEvent.toolsChanged);
      }
      async.elapse(const Duration(seconds: 1));
      expect(client.listed, 2);
      expect(session().catalog!.tools.single.name, 'seul');
      expect(fakes.servers.catalogs['s']!.tools.single.name, 'seul');
    });
  });

  test('transport changé côté serveur : redétecté', () {
    run((async, client) {
      fakes.servers.rows['s'] = server('s')
          .copyWith(detectedTransport: () => McpTransport.sse);
      client.connectFailure = const HttpFailure(404);
      manager.start();
      async.flushMicrotasks();
      expect(client.connections.map((e) => e.transport), [
        McpTransport.sse,
        null,
      ]);
    });
  });

  test('hors ligne au démarrage : dernier contenu connu', () {
    run((async, client) {
      manager.start();
      async.flushMicrotasks();
      unawaited(manager.close());
      async.flushMicrotasks();
      fakes.clients['s'] = FakeMcpClient()
        ..connectFailure = const HostUnreachable();
      manager = ServerManager(
        servers: fakes.servers,
        secrets: fakes.secrets,
        connectivity: fakes.connectivity,
        createClient: fakes.client,
      )..start();
      async.flushMicrotasks();
      expect(session().phase, SessionPhase.offline);
      expect(session().catalog!.tools, hasLength(2));
    });
  });
}
