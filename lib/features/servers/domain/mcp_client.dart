import '../../../core/domain/value_object.dart';
import '../../../core/errors/result.dart';

/// Connexion à un serveur MCP. Aucun type du SDK ne traverse cette interface.
abstract interface class McpClient {
  /// Remplace la connexion en cours. Une nouvelle demande ou [close] fait
  /// échouer la précédente avec [Cancelled].
  Future<Result<McpServerInfo>> connect(McpEndpoint endpoint);

  Stream<McpEvent> get events;

  Future<Result<List<McpTool>>> listTools();

  Future<Result<List<McpResource>>> listResources();

  Future<Result<List<McpPrompt>>> listPrompts();

  Future<Result<List<McpResourceTemplate>>> listResourceTemplates();

  Future<Result<List<McpResourceContent>>> readResource(String uri);

  Future<Result<List<McpPromptMessage>>> getPrompt(
    String name, {
    Map<String, String> arguments,
  });

  /// Un outil qui échoue donne un [Ok] avec [McpToolResult.isError].
  /// Terminer [cancel] annule l'appel.
  Future<Result<McpToolResult>> callTool(
    String name,
    Map<String, Object?> arguments, {
    Duration timeout,
    Future<void>? cancel,
  });

  Future<void> close();
}

enum McpTransport { streamableHttp, sse }

enum McpEvent {
  toolsChanged,
  resourcesChanged,
  promptsChanged,

  /// Coupée par le serveur ou le réseau, pas par l'app.
  closed,
}

class McpEndpoint {
  const McpEndpoint({
    required this.url,
    this.transport,
    this.headers = const {},
  });

  final Uri url;

  /// `null` : essayer Streamable HTTP, puis HTTP+SSE.
  final McpTransport? transport;

  /// Peut contenir des secrets : ne jamais journaliser les valeurs.
  final Map<String, String> headers;
}

class McpServerInfo {
  const McpServerInfo({
    required this.name,
    required this.version,
    required this.protocolVersion,
    required this.capabilities,
    required this.transport,
    this.instructions,
  });

  final String name;
  final String version;
  final String protocolVersion;
  final Map<String, Object?> capabilities;
  final String? instructions;

  /// Celui qui a fonctionné.
  final McpTransport transport;

  bool offers(String capability) => capabilities.containsKey(capability);
}

final class McpTool extends ValueObject {
  const McpTool({
    required this.name,
    required this.inputSchema,
    this.title,
    this.description,
    this.readOnlyHint,
    this.destructiveHint,
  });

  final String name;
  final String? title;
  final String? description;
  final Map<String, Object?> inputSchema;

  /// Déclarations du serveur, `null` s'il ne dit rien. Ce sont des indices :
  /// elles ne dispensent jamais de la confirmation.
  final bool? readOnlyHint;
  final bool? destructiveHint;

  /// Dans le doute, un outil est supposé modifier des données.
  bool get mayModify => readOnlyHint != true;

  @override
  List<Object?> get props => [
    name,
    title,
    description,
    inputSchema,
    readOnlyHint,
    destructiveHint,
  ];
}

final class McpResource extends ValueObject {
  const McpResource({
    required this.uri,
    required this.name,
    this.description,
    this.mimeType,
    this.size,
  });

  final String uri;
  final String name;
  final String? description;
  final String? mimeType;

  /// En octets, si le serveur l'annonce.
  final int? size;

  @override
  List<Object?> get props => [uri, name, description, mimeType, size];
}

/// Famille de ressources, dont l'adresse contient des parties à remplir.
final class McpResourceTemplate extends ValueObject {
  const McpResourceTemplate({
    required this.uriTemplate,
    required this.name,
    this.description,
    this.mimeType,
  });

  final String uriTemplate;
  final String name;
  final String? description;
  final String? mimeType;

  @override
  List<Object?> get props => [uriTemplate, name, description, mimeType];
}

/// Contenu lu : [text], ou des données binaires dont seule la taille est
/// gardée.
class McpResourceContent {
  const McpResourceContent({
    required this.uri,
    this.mimeType,
    this.text,
    this.binarySize = 0,
  });

  final String uri;
  final String? mimeType;
  final String? text;
  final int binarySize;
}

final class McpPrompt extends ValueObject {
  const McpPrompt({
    required this.name,
    this.title,
    this.description,
    this.arguments = const [],
  });

  final String name;
  final String? title;
  final String? description;
  final List<McpPromptArgument> arguments;

  @override
  List<Object?> get props => [name, title, description, arguments];
}

final class McpPromptArgument extends ValueObject {
  const McpPromptArgument({
    required this.name,
    this.description,
    this.isRequired = false,
  });

  final String name;
  final String? description;
  final bool isRequired;

  @override
  List<Object?> get props => [name, description, isRequired];
}

class McpPromptMessage {
  const McpPromptMessage({required this.fromUser, required this.text});

  final bool fromUser;

  /// `null` pour un contenu qui n'est pas du texte.
  final String? text;
}

class McpToolResult {
  const McpToolResult({
    required this.text,
    required this.isError,
    required this.raw,
  });

  /// Les blocs de texte, mis bout à bout.
  final String text;
  final bool isError;

  /// Réponse complète, au format JSON du protocole.
  final Map<String, Object?> raw;
}
