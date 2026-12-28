import 'dart:convert';

import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

import '../support/fake_llm_provider.dart';
import '../support/llm_provider_contract.dart';
import 'claude_wire.dart';
import 'gemini_wire.dart';
import 'openai_wire.dart';

/// Adaptateur de référence : le contrat joué sans aucun format de service.
class _Reference implements Harness {
  final _provider = FakeLlmProvider();

  @override
  bool get closed => _provider.cancelled == 1;

  @override
  LlmProvider build(List<Script> scripts) =>
      _provider..replies = [for (final script in scripts) _events(script)];

  static List<LlmEvent> _events(Script script) {
    switch (script) {
      case Hang():
        return const [LlmTextDelta('Début')];
      case Fails(:final reason):
        return [
          LlmFailed(switch (reason) {
            Failing.badKey => const AiKeyInvalid(),
            Failing.noCredit => const AiQuotaExceeded(),
            Failing.tooManyRequests => const RateLimited(),
            Failing.down => const ServiceUnavailable(),
            Failing.tooLong => const AiContextTooLong(),
            Failing.noModel => const AiModelUnknown(),
          }),
        ];
      case Reply(:final text, :final calls, :final cut):
        final done = [
          for (final call in calls)
            LlmToolCall.of(
              id: call.id,
              name: call.name,
              arguments: jsonDecode(call.parts.join()) as Map<String, Object?>,
            ),
        ];
        return [
          for (final part in text) LlmTextDelta(part),
          for (final (index, call) in done.indexed) ...[
            LlmToolCallStarted(call.id, call.name),
            for (final part in calls[index].parts)
              LlmToolCallArgumentsDelta(call.id, part),
            LlmToolCallComplete(call),
          ],
          const LlmUsage(inputTokens: 25, outputTokens: 12),
          if (cut)
            const LlmFailed(ConnectionLost())
          else
            LlmDone(
              stop: done.isEmpty ? LlmStop.endTurn : LlmStop.toolUse,
              message: LlmAssistantMessage(text: text.join(), toolCalls: done),
              inputTokens: 25,
              outputTokens: 12,
            ),
        ];
    }
  }
}

void main() {
  llmProviderContract('référence', _Reference.new);
  llmProviderContract('Claude', () => HttpHarness(ClaudeWire()));
  llmProviderContract('OpenAI', () => HttpHarness(OpenAiWire()));
  llmProviderContract('Gemini', () => HttpHarness(GeminiWire()));
}
