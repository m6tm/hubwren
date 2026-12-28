import 'dart:async';
import 'dart:io';

import '../../../core/domain/url_policy.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/network_exception.dart';
import '../domain/connection_tester.dart';
import '../domain/mcp_client.dart';

class IoConnectionTester implements ConnectionTester {
  const IoConnectionTester(
    this._createClient, {
    this.socketTimeout = const Duration(seconds: 10),
  });

  /// Un identifiant `null` : serveur pas encore enregistré.
  final McpClient Function(String? serverId) _createClient;
  final Duration socketTimeout;

  @override
  Stream<TestEvent> run(McpEndpoint endpoint, {String? serverId}) {
    final client = _createClient(serverId);
    late final StreamController<TestEvent> events;
    events = StreamController(
      onListen: () async {
        try {
          await _run(endpoint, client, (event) {
            if (!events.isClosed) events.add(event);
            return !events.isClosed && events.hasListener;
          });
        } finally {
          await client.close();
          unawaited(events.close());
        }
      },
      onCancel: client.close,
    );
    return events.stream;
  }

  /// [emit] rend `false` quand plus personne n'écoute.
  Future<void> _run(
    McpEndpoint endpoint,
    McpClient client,
    bool Function(TestEvent) emit,
  ) async {
    final url = endpoint.url;
    if (!emit(const TestStarted(TestStep.address))) return;
    if (!UrlPolicy.allows(url)) {
      emit(const TestFailed(TestStep.address, UrlRefused()));
      return;
    }

    if (!emit(const TestStarted(TestStep.network))) return;
    try {
      final socket = await Socket.connect(
        url.host,
        url.port,
        timeout: socketTimeout,
      );
      if (url.scheme == 'https') {
        if (!emit(const TestStarted(TestStep.security))) {
          socket.destroy();
          return;
        }
        try {
          final secure = await SecureSocket.secure(
            socket,
            host: url.host,
          ).timeout(socketTimeout);
          secure.destroy();
        } catch (error) {
          socket.destroy();
          emit(TestFailed(TestStep.security, _failure(error)));
          return;
        }
      } else {
        socket.destroy();
      }
    } catch (error) {
      emit(TestFailed(TestStep.network, _failure(error)));
      return;
    }

    if (!emit(const TestStarted(TestStep.protocol))) return;
    switch (await client.connect(endpoint)) {
      case Err(:final failure):
        final auth = failure is AuthRequired || failure is AccessDenied;
        emit(TestFailed(auth ? TestStep.auth : TestStep.protocol, failure));
      case Ok(value: final server):
        if (!emit(const TestStarted(TestStep.content))) return;
        final tools = server.offers('tools')
            ? await client.listTools()
            : const Ok(<McpTool>[]);
        if (tools case Err(:final failure)) {
          emit(TestFailed(TestStep.content, failure));
          return;
        }
        emit(
          TestSucceeded(
            server: server,
            tools: (tools as Ok<List<McpTool>>).value.length,
            resources: server.offers('resources')
                ? _count(await client.listResources())
                : 0,
            prompts: server.offers('prompts')
                ? _count(await client.listPrompts())
                : 0,
          ),
        );
    }
  }

  static int _count(Result<List<Object?>> result) => switch (result) {
    Ok(:final value) => value.length,
    Err() => 0,
  };

  static AppFailure _failure(Object error) => switch (networkFailure(error)) {
    final failure? => failure,
    null => HostUnreachable('${error.runtimeType}'),
  };
}
