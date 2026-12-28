import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/network/logging_http_client.dart';
import 'package:hubwren/core/storage/app_database.dart';
import 'package:hubwren/features/ai_providers/data/claude_provider.dart';
import 'package:hubwren/features/ai_providers/data/drift_ai_provider_repository.dart';
import 'package:hubwren/features/ai_providers/data/gemini_provider.dart';
import 'package:hubwren/features/ai_providers/data/http_llm_provider.dart';
import 'package:hubwren/features/ai_providers/data/openai_provider.dart';
import 'package:hubwren/features/ai_providers/domain/ai_accounts.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';

import '../support/fakes.dart';

void main() {
  test('la clé n’est ni en base, ni au journal, ni dans une erreur', () async {
    const key = 'sk-ant-SECRET0123456789abcdef';
    final folder = await Directory.systemTemp.createTemp('hubwren');
    addTearDown(() => folder.delete(recursive: true));
    final db = AppDatabase(NativeDatabase(File('${folder.path}/app.db')));
    final secrets = FakeSecretStore();
    final log = <String>[];
    var sent = 0;
    final client = LoggingHttpClient(
      log.add,
      withHeaderNames: true,
      inner: MockClient((request) async {
        if ('${request.headers}'.contains(key)) sent++;
        return http.Response('{"error":{"message":"refus de $key"}}', 401);
      }),
    );
    final accounts = AiAccounts(
      repository: DriftAiProviderRepository(db, secrets),
      secrets: secrets,
      provider: (type) {
        ReadApiKey readKey() =>
            () => secrets.read(SecretKey.aiKey(type.name));
        return switch (type) {
          AiProviderType.claude => ClaudeProvider(
            readKey: readKey(),
            client: client,
          ),
          AiProviderType.openai => OpenAiProvider(
            readKey: readKey(),
            client: client,
          ),
          AiProviderType.gemini => GeminiProvider(
            readKey: readKey(),
            client: client,
          ),
        };
      },
    );
    for (final type in AiProviderType.values) {
      expect(await accounts.saveKey(type, key), isA<Ok<void>>());
      final failure = (await accounts.testKey(type) as Err).failure;
      expect(failure, isA<AiKeyInvalid>());
      expect(failure.detail, 'refus de ***');
    }
    await db.close();
    expect(sent, 3);
    expect(log, hasLength(3));
    expect(log.join(), isNot(contains('SECRET')));
    for (final file in folder.listSync().whereType<File>()) {
      expect(
        String.fromCharCodes(file.readAsBytesSync()),
        isNot(contains('SECRET')),
      );
    }
  });
}
