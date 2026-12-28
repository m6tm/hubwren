import 'dart:async';
import 'dart:math';

import '../../../core/domain/connectivity.dart';
import '../../../core/domain/secret_store.dart';
import '../../../core/errors/result.dart';
import 'mcp_client.dart';
import 'mcp_server.dart';
import 'server_catalog.dart';
import 'server_draft.dart';
import 'server_repository.dart';
import 'server_session.dart';

/// Tient une connexion par serveur activé, et la rétablit quand elle tombe.
///
/// Un appel d'outil interrompu n'est jamais rejoué : seule la connexion l'est.
class ServerManager {
  ServerManager({
    required this._servers,
    required this._secrets,
    required this._connectivity,
    required this._createClient,
    Random? random,
    this._now = DateTime.now,
  }) : _random = random ?? Random();

  static const maxAttempts = 8;
  static const _firstDelay = Duration(seconds: 1);
  static const maxDelay = Duration(minutes: 1);

  /// Contrôle régulier tant que l'app est à l'écran.
  static const checkInterval = Duration(minutes: 2);

  /// Au retour dans l'app, un contenu plus récent n'est pas rechargé.
  static const _freshFor = Duration(seconds: 30);

  final ServerRepository _servers;
  final SecretStore _secrets;
  final Connectivity _connectivity;
  final McpClient Function(String serverId) _createClient;
  final Random _random;
  final DateTime Function() _now;

  final Map<String, _Connection> _connections = {};
  final _changes = StreamController<void>.broadcast();
  List<String> _order = const [];
  StreamSubscription<void>? _serversWatch;
  StreamSubscription<void>? _networkWatch;
  Timer? _check;
  bool _paused = false;
  bool _loaded = false;
  AppFailure? _storageFailure;

  /// L'état de tous les serveurs, tout de suite puis à chaque changement.
  Stream<List<ServerSession>> watch() => Stream.multi((listener) {
    void emit() {
      if (_storageFailure case final failure?) {
        listener.addError(failure);
      } else if (_loaded) {
        listener.add(current);
      }
    }

    emit();
    final changes = _changes.stream.listen((_) => emit());
    listener.onCancel = changes.cancel;
  });

  List<ServerSession> get current => [
    for (final id in _order) ?_connections[id]?.session,
  ];

  ServerSession? session(String serverId) => _connections[serverId]?.session;

  /// Connexion à utiliser pour lire ou appeler un outil.
  McpClient? client(String serverId) => _connections[serverId]?.client;

  void start() {
    _serversWatch ??= _servers.watchAll().listen(
      _reconcile,
      onError: (Object error) {
        _storageFailure = error is AppFailure
            ? error
            : UnknownFailure('${error.runtimeType}');
        _notify();
      },
    );
    _networkWatch ??= _connectivity.changes.listen((hasNetwork) {
      if (_paused) return;
      if (hasNetwork) return _wake(force: true);
      for (final connection in _connections.values) {
        connection.loseNetwork();
      }
    });
    _startChecks();
  }

  /// L'app passe en arrière-plan : plus aucune tentative ni contrôle.
  void pause() {
    _paused = true;
    _check?.cancel();
    for (final connection in _connections.values) {
      connection.cancelRetry();
    }
  }

  void resume() {
    if (!_paused) return;
    _paused = false;
    _startChecks();
    _wake();
  }

  /// Relance la connexion, par exemple après une modification.
  Future<void> reconnect(String serverId) async =>
      _connections[serverId]?.open(fresh: true);

  /// Recharge outils, ressources et prompts, en se reconnectant au besoin.
  Future<void> refresh(String serverId) async =>
      _connections[serverId]?.refresh();

  Future<void> refreshAll() =>
      Future.wait([for (final c in _connections.values) c.refresh()]);

  Future<void> close() async {
    _check?.cancel();
    final connections = [..._connections.values];
    _connections.clear();
    await Future.wait([
      for (final c in connections) c.dispose(),
      ?_serversWatch?.cancel(),
      ?_networkWatch?.cancel(),
    ]);
    await _changes.close();
  }

  void _startChecks() {
    _check?.cancel();
    _check = Timer.periodic(checkInterval, (_) {
      for (final connection in _connections.values) {
        if (connection.session.isConnected) unawaited(connection.refresh());
      }
    });
  }

  void _wake({bool force = false}) {
    for (final connection in _connections.values) {
      unawaited(connection.wake(force: force));
    }
  }

  void _reconcile(List<McpServer> servers) {
    _loaded = true;
    _storageFailure = null;
    _order = [for (final server in servers) server.id];
    for (final id in _connections.keys.toSet().difference(_order.toSet())) {
      unawaited(_connections.remove(id)!.dispose());
    }
    for (final server in servers) {
      final existing = _connections[server.id];
      if (existing == null) {
        final added = _connections[server.id] = _Connection(this, server);
        unawaited(added.start());
      } else {
        existing.update(server);
      }
    }
    _notify();
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }
}

class _Connection {
  _Connection(this._manager, McpServer server)
    : client = _manager._createClient(server.id),
      session = ServerSession(
        server: server,
        phase: server.enabled ? SessionPhase.connecting : SessionPhase.disabled,
      ) {
    _events = client.events.listen(_onEvent);
  }

  final ServerManager _manager;
  final McpClient client;
  ServerSession session;
  late final StreamSubscription<McpEvent> _events;
  Timer? _retry;
  Timer? _reload;
  int _attempts = 0;
  DateTime? _refreshedAt;

  /// Change à chaque ouverture ou fermeture : une réponse plus ancienne est
  /// ignorée.
  int _generation = 0;

  McpServer get _server => session.server;

  void _set(ServerSession next) {
    session = next;
    _manager._notify();
  }

  Future<void> start() async {
    final cached = await _manager._servers.readCatalog(_server.id);
    if (cached case Ok(value: final catalog?) when session.catalog == null) {
      _set(session.copyWith(catalog: catalog, failure: session.failure));
    }
    if (_server.enabled && _generation == 0) await open();
  }

  void update(McpServer server) {
    final before = _server;
    session = session.copyWith(
      server: server,
      failure: session.failure,
      refreshing: session.refreshing,
      willRetry: session.willRetry,
    );
    if (!server.enabled) {
      if (before.enabled) unawaited(_disable());
    } else if (!before.enabled ||
        before.url != server.url ||
        before.transport != server.transport ||
        '${before.headers}' != '${server.headers}' ||
        '${before.secretHeaders}' != '${server.secretHeaders}') {
      unawaited(open(fresh: true));
    }
  }

  Future<void> _disable() async {
    _generation++;
    cancelRetry();
    _set(session.copyWith(phase: SessionPhase.disabled));
    await client.close();
  }

  Future<void> open({bool fresh = false}) async {
    if (!_server.enabled) return;
    if (fresh) _attempts = 0;
    final generation = ++_generation;
    cancelRetry();
    _set(session.copyWith(phase: SessionPhase.connecting));

    if (!await _manager._connectivity.hasNetwork()) {
      if (generation == _generation) _fail(const NetworkOffline());
      return;
    }
    final prepared = await ServerDraft.of(_server)
        .toEndpoint(_manager._secrets, serverId: _server.id);
    if (generation != _generation) return;
    if (prepared case Err(:final failure)) return _fail(failure);
    final endpoint = (prepared as Ok<McpEndpoint>).value;
    final known = _server.transport ?? _server.detectedTransport;

    var result = await client.connect(
      McpEndpoint(
        url: endpoint.url,
        transport: known,
        headers: endpoint.headers,
      ),
    );
    if (generation != _generation) return;
    // Le serveur a pu changer de transport depuis la dernière détection.
    if (result case Err(:final failure)
        when _server.transport == null &&
            known != null &&
            (failure is HttpFailure || failure is McpProtocolError)) {
      result = await client.connect(endpoint);
      if (generation != _generation) return;
    }
    switch (result) {
      case Err(:final failure):
        _fail(failure);
      case Ok(value: final info):
        _set(session.copyWith(phase: SessionPhase.connecting, info: info));
        await _load(info);
    }
  }

  /// Lit tout ce que le serveur propose. Il n'est « connecté » qu'ensuite.
  Future<void> _load(McpServerInfo info) async {
    final generation = _generation;
    final previous = session.catalog;
    final tools = info.offers('tools')
        ? await client.listTools()
        : const Ok(<McpTool>[]);
    if (generation != _generation) return;
    if (tools case Err(:final failure)) return _fail(failure);

    // Un échec sur le reste ne prive pas des outils.
    AppFailure? partial;
    T? take<T>(Result<T> result) {
      if (result case Ok(:final value)) return value;
      partial ??= (result as Err<T>).failure;
      return null;
    }

    final resources = info.offers('resources')
        ? take(await client.listResources()) ?? previous?.resources ?? const []
        : null;
    // Facultatif, et souvent absent même quand les ressources existent.
    final templates = info.offers('resources')
        ? switch (await client.listResourceTemplates()) {
            Ok(:final value) => value,
            Err() => previous?.templates ?? const <McpResourceTemplate>[],
          }
        : const <McpResourceTemplate>[];
    final prompts = info.offers('prompts')
        ? take(await client.listPrompts()) ?? previous?.prompts ?? const []
        : null;
    if (generation != _generation) return;

    final catalog = ServerCatalog(
      tools: (tools as Ok<List<McpTool>>).value,
      resources: resources,
      templates: templates,
      prompts: prompts,
    );
    _attempts = 0;
    _refreshedAt = _manager._now();
    _set(
      session.copyWith(
        phase: SessionPhase.connected,
        catalog: catalog,
        failure: partial,
      ),
    );
    if (catalog != previous) {
      await _manager._servers.saveCatalog(_server.id, catalog);
    }
    await _persist(ServerStatus.connected, transport: info.transport);
  }

  Future<void> refresh() async {
    if (!_server.enabled || session.phase == SessionPhase.connecting) return;
    final info = session.info;
    if (!session.isConnected || info == null) return open(fresh: true);
    if (session.refreshing) return;
    _set(session.copyWith(refreshing: true, failure: session.failure));
    await _load(info);
  }

  Future<void> wake({bool force = false}) async {
    switch (session.phase) {
      case SessionPhase.connected:
        final at = _refreshedAt;
        final stale =
            at == null ||
            _manager._now().difference(at) > ServerManager._freshFor;
        if (force || stale) await refresh();
      case SessionPhase.offline:
        await open(fresh: true);
      case SessionPhase.connecting ||
          SessionPhase.disabled ||
          SessionPhase.authRequired ||
          SessionPhase.error:
        break;
    }
  }

  void _onEvent(McpEvent event) {
    if (event == McpEvent.closed) {
      if (session.isConnected) _fail(const ConnectionLost());
      return;
    }
    // Un serveur peut annoncer plusieurs changements d'affilée.
    _reload?.cancel();
    _reload = Timer(const Duration(milliseconds: 300), () {
      if (session.isConnected) unawaited(refresh());
    });
  }

  /// Le dire tout de suite, sans attendre l'échec du prochain échange.
  void loseNetwork() {
    if (const {
      SessionPhase.disabled,
      SessionPhase.authRequired,
    }.contains(session.phase)) {
      return;
    }
    _generation++;
    cancelRetry();
    _fail(const NetworkOffline());
  }

  void _fail(AppFailure failure) {
    final wasConnected = session.isConnected;
    final (phase, transient) = switch (failure) {
      AuthRequired() => (SessionPhase.authRequired, false),
      NetworkOffline() ||
      RequestTimeout() ||
      HostUnreachable() ||
      ConnectionLost() ||
      ServiceUnavailable() ||
      RateLimited() => (SessionPhase.offline, true),
      // Une connexion qui marchait mérite un nouvel essai : le serveur a pu
      // redémarrer et oublier la session.
      _ => (SessionPhase.error, wasConnected),
    };
    // Sans réseau, c'est son retour qui relance.
    final willRetry =
        transient &&
        failure is! NetworkOffline &&
        !_manager._paused &&
        _attempts < ServerManager.maxAttempts;
    _set(
      session.copyWith(phase: phase, failure: failure, willRetry: willRetry),
    );
    if (willRetry) {
      final wait = wasConnected && _attempts == 0
          ? Duration.zero
          : _delay(failure);
      _attempts++;
      _retry = Timer(wait, () => unawaited(open()));
    }
    unawaited(
      _persist(switch (phase) {
        SessionPhase.authRequired => ServerStatus.authRequired,
        SessionPhase.offline => ServerStatus.offline,
        _ => ServerStatus.error,
      }),
    );
  }

  /// Délai doublé à chaque essai, plafonné, avec une part de hasard pour que
  /// tous les téléphones ne reviennent pas au même instant.
  Duration _delay(AppFailure failure) {
    final base = ServerManager._firstDelay * pow(2, min(_attempts, 10)).toInt();
    final capped = base > ServerManager.maxDelay
        ? ServerManager.maxDelay
        : base;
    final jittered = capped * (0.5 + _manager._random.nextDouble() / 2);
    final asked = failure is RateLimited ? failure.retryAfter : null;
    return asked != null && asked > jittered ? asked : jittered;
  }

  void cancelRetry() {
    _retry?.cancel();
    _retry = null;
    if (session.willRetry) {
      session = session.copyWith(failure: session.failure);
    }
  }

  Future<void> _persist(ServerStatus status, {McpTransport? transport}) async {
    final detected = _server.transport == null ? transport : null;
    if (_server.status == status &&
        (detected == null || _server.detectedTransport == detected)) {
      return;
    }
    await _manager._servers.saveConnection(
      _server.id,
      status: status,
      at: _manager._now().toUtc(),
      detectedTransport: detected,
    );
  }

  Future<void> dispose() async {
    _generation++;
    _retry?.cancel();
    _reload?.cancel();
    await Future.wait([_events.cancel(), client.close()]);
  }
}
