import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/result.dart';
import '../domain/ai_provider_config.dart';
import '../domain/llm_model.dart';

/// Fournisseurs dont la clé est enregistrée.
final aiConfigsProvider = StreamProvider<Map<AiProviderType, AiProviderConfig>>(
  (ref) => ref
      .watch(aiProviderRepositoryProvider)
      .watchAll()
      .map((all) => {for (final config in all) config.type: config}),
);

/// Derniers caractères de la clé, vide si on ne peut pas les montrer.
final keyHintProvider = FutureProvider.autoDispose
    .family<String, AiProviderType>(
      (ref, type) async =>
          switch (await ref.watch(aiAccountsProvider).keyHint(type)) {
            Ok(:final value) => value ?? '',
            Err() => '',
          },
    );

final modelCatalogProvider = FutureProvider.autoDispose
    .family<ModelCatalog, AiProviderType>(
      (ref, type) => ref.watch(aiAccountsProvider).models(type),
    );

/// Noms de marque, identiques dans toutes les langues.
extension AiProviderLabels on AiProviderType {
  String get label => switch (this) {
    AiProviderType.claude => 'Claude',
    AiProviderType.openai => 'OpenAI',
    AiProviderType.gemini => 'Gemini',
  };

  String get company => switch (this) {
    AiProviderType.claude => 'Anthropic',
    AiProviderType.openai => 'OpenAI',
    AiProviderType.gemini => 'Google',
  };

  /// Page où créer une clé.
  String get keySite => switch (this) {
    AiProviderType.claude => 'platform.claude.com/settings/keys',
    AiProviderType.openai => 'platform.openai.com/api-keys',
    AiProviderType.gemini => 'aistudio.google.com/apikey',
  };
}
