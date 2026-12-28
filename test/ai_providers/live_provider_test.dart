import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/ai_providers/data/claude_provider.dart';
import 'package:hubwren/features/ai_providers/data/gemini_provider.dart';
import 'package:hubwren/features/ai_providers/data/openai_provider.dart';
import 'package:hubwren/features/ai_providers/domain/llm_provider.dart';

/// Vrais services, avec une clé fausse : rien n'est généré ni facturé.
void main() {
  for (final (name, create) in [
    ('Claude', ClaudeProvider.new),
    ('OpenAI', OpenAiProvider.new),
    ('Gemini', GeminiProvider.new),
  ]) {
    test('$name refuse une clé fausse', () async {
      final client = http.Client();
      addTearDown(client.close);
      final provider = create(
        readKey: () async => const Ok(Secret('cle-invalide')),
        client: client,
      );
      final models = await provider.listModels();
      expect((models as Err).failure, isA<AiKeyInvalid>());
      final reply = await provider
          .send(const LlmRequest(model: 'm', messages: [LlmUserMessage('a')]))
          .single;
      expect((reply as LlmFailed).failure, isA<AiKeyInvalid>());
    }, skip: const bool.fromEnvironment('LIVE') ? null : 'Demande le réseau');
  }
}
