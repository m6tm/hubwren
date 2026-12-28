import '../domain/mcp_client.dart';
import '../domain/server_catalog.dart';

/// Format de la copie locale. Une copie d'une autre version est ignorée : elle
/// sera refaite à la prochaine connexion.
const _version = 1;

Map<String, Object?> encodeCatalog(ServerCatalog catalog) => {
  'v': _version,
  'tools': [
    for (final tool in catalog.tools)
      {
        'name': tool.name,
        'title': ?tool.title,
        'description': ?tool.description,
        'inputSchema': tool.inputSchema,
        'readOnly': ?tool.readOnlyHint,
        'destructive': ?tool.destructiveHint,
      },
  ],
  if (catalog.resources case final resources?)
    'resources': [
      for (final resource in resources)
        {
          'uri': resource.uri,
          'name': resource.name,
          'description': ?resource.description,
          'mimeType': ?resource.mimeType,
          'size': ?resource.size,
        },
    ],
  'templates': [
    for (final template in catalog.templates)
      {
        'uriTemplate': template.uriTemplate,
        'name': template.name,
        'description': ?template.description,
        'mimeType': ?template.mimeType,
      },
  ],
  if (catalog.prompts case final prompts?)
    'prompts': [
      for (final prompt in prompts)
        {
          'name': prompt.name,
          'title': ?prompt.title,
          'description': ?prompt.description,
          'arguments': [
            for (final argument in prompt.arguments)
              {
                'name': argument.name,
                'description': ?argument.description,
                'required': argument.isRequired,
              },
          ],
        },
    ],
};

ServerCatalog? decodeCatalog(Map<String, Object?> json) {
  if (json['v'] != _version) return null;
  List<Map<String, Object?>>? list(Map<String, Object?> from, String key) =>
      (from[key] as List<Object?>?)?.cast();
  return ServerCatalog(
    tools: [
      for (final tool in list(json, 'tools')!)
        McpTool(
          name: tool['name']! as String,
          title: tool['title'] as String?,
          description: tool['description'] as String?,
          inputSchema: tool['inputSchema']! as Map<String, Object?>,
          readOnlyHint: tool['readOnly'] as bool?,
          destructiveHint: tool['destructive'] as bool?,
        ),
    ],
    resources: list(json, 'resources')
        ?.map(
          (resource) => McpResource(
            uri: resource['uri']! as String,
            name: resource['name']! as String,
            description: resource['description'] as String?,
            mimeType: resource['mimeType'] as String?,
            size: resource['size'] as int?,
          ),
        )
        .toList(),
    templates: [
      for (final template in list(json, 'templates')!)
        McpResourceTemplate(
          uriTemplate: template['uriTemplate']! as String,
          name: template['name']! as String,
          description: template['description'] as String?,
          mimeType: template['mimeType'] as String?,
        ),
    ],
    prompts: list(json, 'prompts')
        ?.map(
          (prompt) => McpPrompt(
            name: prompt['name']! as String,
            title: prompt['title'] as String?,
            description: prompt['description'] as String?,
            arguments: [
              for (final argument in list(prompt, 'arguments')!)
                McpPromptArgument(
                  name: argument['name']! as String,
                  description: argument['description'] as String?,
                  isRequired: argument['required'] == true,
                ),
            ],
          ),
        )
        .toList(),
  );
}
