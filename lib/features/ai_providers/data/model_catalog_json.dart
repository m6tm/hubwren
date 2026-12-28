import '../domain/llm_model.dart';

List<Object?> encodeModels(List<LlmModel> models) => [
  for (final model in models)
    {
      'id': model.id,
      'name': model.name,
      'context': ?model.contextWindow,
      'output': ?model.maxOutputTokens,
      'tools': ?model.supportsTools,
    },
];

List<LlmModel> decodeModels(List<Object?> json) => [
  for (final model in json.cast<Map<String, Object?>>())
    LlmModel(
      id: model['id']! as String,
      name: model['name'] as String?,
      contextWindow: model['context'] as int?,
      maxOutputTokens: model['output'] as int?,
      supportsTools: model['tools'] as bool?,
    ),
];
