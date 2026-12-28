import '../../../core/domain/value_object.dart';
import '../../../core/logging/redactor.dart';
import 'mcp_client.dart';

enum ServerStatus { unknown, connected, authRequired, offline, error }

/// Un serveur MCP enregistré. Ne porte aucun secret : [secretHeaders] ne donne
/// que des noms, dont les valeurs sont dans le coffre.
final class McpServer extends ValueObject {
  McpServer({
    required this.id,
    required this.name,
    required this.url,
    this.transport,
    this.detectedTransport,
    this.isGateway = false,
    Map<String, String> headers = const {},
    Set<String> secretHeaders = const {},
    this.enabled = true,
    this.status = ServerStatus.unknown,
    this.statusAt,
  }) : headers = Map.unmodifiable(headers),
       secretHeaders = Set.unmodifiable(secretHeaders) {
    for (final MapEntry(:key, :value) in headers.entries) {
      if (Redactor.isSensitiveName(key) || Redactor.containsSecret(value)) {
        throw ArgumentError.value(key, 'headers', 'À ranger dans le coffre');
      }
    }
    if (urlHoldsSecret(url)) {
      throw ArgumentError.value(url.host, 'url', 'Contient un secret');
    }
  }

  final String id;
  final String name;
  final Uri url;

  /// Choix de l'utilisateur, `null` pour la détection automatique.
  final McpTransport? transport;

  /// Résultat de la dernière détection, pour ne pas la refaire chaque fois.
  final McpTransport? detectedTransport;

  /// L'adresse est celle d'une passerelle vers un serveur stdio.
  final bool isGateway;
  final Map<String, String> headers;
  final Set<String> secretHeaders;
  final bool enabled;
  final ServerStatus status;
  final DateTime? statusAt;

  /// Certains services placent la clé dans l'adresse, qui n'a pas sa place dans
  /// la base.
  static bool urlHoldsSecret(Uri url) =>
      url.userInfo.isNotEmpty ||
      Redactor.containsSecret('$url') ||
      url.queryParametersAll.keys.any(Redactor.isSensitiveName);

  McpServer copyWith({
    String? name,
    Uri? url,
    McpTransport? Function()? transport,
    McpTransport? Function()? detectedTransport,
    bool? isGateway,
    Map<String, String>? headers,
    Set<String>? secretHeaders,
    bool? enabled,
    ServerStatus? status,
    DateTime? statusAt,
  }) => McpServer(
    id: id,
    name: name ?? this.name,
    url: url ?? this.url,
    transport: transport == null ? this.transport : transport(),
    detectedTransport: detectedTransport == null
        ? this.detectedTransport
        : detectedTransport(),
    isGateway: isGateway ?? this.isGateway,
    headers: headers ?? this.headers,
    secretHeaders: secretHeaders ?? this.secretHeaders,
    enabled: enabled ?? this.enabled,
    status: status ?? this.status,
    statusAt: statusAt ?? this.statusAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    url,
    transport,
    detectedTransport,
    isGateway,
    headers,
    secretHeaders,
    enabled,
    status,
    statusAt,
  ];
}
