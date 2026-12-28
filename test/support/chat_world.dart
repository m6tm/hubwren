import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/di/domain_providers.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';
import 'package:hubwren/features/chat/domain/chat_engine.dart';
import 'package:hubwren/features/chat/domain/conversation.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';

import 'fakes.dart';

final chatDay = DateTime.utc(2026, 12, 28);

/// Réponse complète du modèle en texte.
List<LlmEvent> says(String text, {LlmStop stop = LlmStop.endTurn}) => [
  LlmTextDelta(text),
  LlmDone(
    stop: stop,
    message: LlmAssistantMessage(text: text),
    inputTokens: 10,
    outputTokens: 5,
  ),
];

/// Demande d'outils. Les noms sont ceux envoyés au modèle : `Notes__echo`.
List<LlmEvent> calls(
  List<(String, Map<String, Object?>)> requested, {
  String text = '',
}) {
  final toolCalls = [
    for (final (index, (name, arguments)) in requested.indexed)
      LlmToolCall.of(id: 'call$index', name: name, arguments: arguments),
  ];
  return [
    if (text.isNotEmpty) LlmTextDelta(text),
    LlmDone(
      stop: LlmStop.toolUse,
      message: LlmAssistantMessage(text: text, toolCalls: toolCalls),
      inputTokens: 10,
      outputTokens: 5,
    ),
  ];
}

/// Une clé Claude, un serveur « Notes » et une conversation `c`.
class ChatWorld {
  ChatWorld() {
    fakes.aiProviders.rows[AiProviderType.claude] = const AiProviderConfig(
      type: AiProviderType.claude,
      defaultModel: 'm1',
    );
    fakes.secrets.values[SecretKey.aiKey('claude')] = const Secret('sk-ant-x');
    fakes.servers.rows['s'] = McpServer(
      id: 's',
      name: 'Notes',
      url: Uri.parse('https://notes.example/mcp'),
    );
    fakes.conversations.rows['c'] = Conversation(
      id: 'c',
      createdAt: chatDay,
      updatedAt: chatDay,
      activeServerIds: const {'s'},
    );
  }

  final fakes = Fakes();
  late final container = ProviderContainer(overrides: fakes.overrides);

  FakeMcpClient get client => fakes.client('s');
  ChatEngine get engine => container.read(chatEngineProvider);
  Turn get turn => engine.turn('c');

  List<Message> get history =>
      fakes.messages.rows.values.where((m) => m.conversationId == 'c').toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  Future<void> start() async {
    addTearDown(container.dispose);
    container.read(serverManagerProvider).start();
    await pumpEventQueue();
  }

  /// Attend que [test] soit vrai de l'état du tour.
  Future<Turn> until(bool Function(Turn turn) test) =>
      engine.watch('c').firstWhere(test).timeout(const Duration(seconds: 10));

  Future<Turn> end() => until((turn) => !turn.isRunning);

  Future<Turn> approval() => until(
    (turn) =>
        turn.phase == TurnPhase.awaitingConfirmation &&
        !turn.approval!.isAnswered,
  );
}
