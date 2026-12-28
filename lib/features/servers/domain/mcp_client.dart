import '../../../core/errors/result.dart';

/// Connexion à un serveur MCP. Aucun type du SDK ne traverse cette interface.
abstract interface class McpClient {
  Future<Result<McpServerInfo>> connect(McpEndpoint endpoint);

  Future<Result<List<McpTool>>> listTools();

  Future<Result<List<McpResource>>> listResources();

  Future<Result<List<McpPrompt>>> listPrompts();

  /// Contenu brut de la ressource, au format JSON du protocole.
  Future<Result<Map<String, Object?>>> readResource(String uri);

  /// Prompt rempli, au format JSON du protocole.
  Future<Result<Map<String, Object?>>> getPrompt(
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

class McpEndpoint {
  const McpEndpoint({
    required this.url,
    this.transport = McpTransport.streamableHttp,
    this.headers = const {},
    this.trustedOAuthHosts = const {},
  });

  final Uri url;
  final McpTransport transport;

  /// Peut contenir des secrets : ne jamais journaliser les valeurs.
  final Map<String, String> headers;

  /// Hôtes d'autorisation, différents de celui du serveur, que l'utilisateur a
  /// acceptés.
  final Set<String> trustedOAuthHosts;
}

class McpServerInfo {
  const McpServerInfo({
    required this.name,
    required this.version,
    required this.protocolVersion,
    required this.capabilities,
    this.instructions,
  });

  final String name;
  final String version;
  final String protocolVersion;
  final Map<String, Object?> capabilities;
  final String? instructions;
}

class McpTool {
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
}

class McpResource {
  const McpResource({required this.uri, required this.name, this.description});

  final String uri;
  final String name;
  final String? description;
}

class McpPrompt {
  const McpPrompt({required this.name, this.description});

  final String name;
  final String? description;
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

/// Ouvre la page d'autorisation et rend l'adresse de retour complète.
abstract interface class McpAuthorizer {
  /// Adresse de retour à déclarer pour la prochaine autorisation.
  Future<Uri> prepareRedirect();

  Future<Uri> authorize(Uri authorizationUrl);
}

sealed class McpFailure extends AppFailure {
  const McpFailure([super.detail]);
}

/// Adresse refusée : HTTP hors du réseau local, par exemple.
final class McpUrlRefused extends McpFailure {
  const McpUrlRefused();
}

final class McpNotConnected extends McpFailure {
  const McpNotConnected();
}

/// Le serveur demande une authentification, absente ou refusée.
final class McpAuthRequired extends McpFailure {
  const McpAuthRequired([super.detail]);
}

/// L'autorisation passe par [host], que l'utilisateur n'a pas accepté.
final class McpOAuthHostUntrusted extends McpFailure {
  const McpOAuthHostUntrusted(this.host);

  final String host;
}

final class McpUnreachable extends McpFailure {
  const McpUnreachable([super.detail]);
}

final class McpHttpError extends McpFailure {
  const McpHttpError(this.status, [super.detail]);

  final int status;
}

final class McpTimeout extends McpFailure {
  const McpTimeout();
}

final class McpCancelled extends McpFailure {
  const McpCancelled();
}

/// Erreur renvoyée par le serveur dans le protocole MCP.
final class McpServerError extends McpFailure {
  const McpServerError(this.code, [super.detail]);

  final int code;
}

/// Réponse incompréhensible ou contraire au protocole.
final class McpProtocolError extends McpFailure {
  const McpProtocolError([super.detail]);
}
