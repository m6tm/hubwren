import '../../../core/domain/value_object.dart';
import 'mcp_client.dart';

/// Ce qu'un serveur propose. Une liste `null` : le serveur n'a pas cette
/// fonction.
final class ServerCatalog extends ValueObject {
  const ServerCatalog({
    this.tools = const [],
    this.resources,
    this.templates = const [],
    this.prompts,
  });

  final List<McpTool> tools;
  final List<McpResource>? resources;
  final List<McpResourceTemplate> templates;
  final List<McpPrompt>? prompts;

  @override
  List<Object?> get props => [tools, resources, templates, prompts];
}
