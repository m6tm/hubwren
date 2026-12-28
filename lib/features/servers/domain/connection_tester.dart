import '../../../core/errors/result.dart';
import 'mcp_client.dart';

/// Étapes d'un test de connexion, dans l'ordre.
enum TestStep { address, network, security, protocol, auth, content }

sealed class TestEvent {
  const TestEvent();
}

class TestStarted extends TestEvent {
  const TestStarted(this.step);

  final TestStep step;
}

class TestFailed extends TestEvent {
  const TestFailed(this.step, this.failure);

  final TestStep step;
  final AppFailure failure;
}

class TestSucceeded extends TestEvent {
  const TestSucceeded({
    required this.server,
    required this.tools,
    required this.resources,
    required this.prompts,
  });

  final McpServerInfo server;
  final int tools;
  final int resources;
  final int prompts;
}

abstract interface class ConnectionTester {
  /// Se termine par [TestFailed] ou [TestSucceeded]. Ne garde rien. Arrêter
  /// l'écoute arrête le test.
  Stream<TestEvent> run(McpEndpoint endpoint, {String? serverId});
}
