import '../../../core/domain/new_id.dart';
import '../../../core/domain/secret.dart';
import '../../../core/domain/secret_store.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/redactor.dart';
import '../../../core/domain/url_policy.dart';
import 'mcp_client.dart';
import 'mcp_server.dart';
import 'server_repository.dart';

enum DraftError {
  nameMissing,
  urlInvalid,
  urlInsecure,
  urlHoldsSecret,
  headerNameInvalid,
  headerNameReserved,
  headerNameDuplicate,
  headerValueMissing,
  headerValueInvalid,
}

class HeaderDraft {
  const HeaderDraft({
    this.name = '',
    this.value = '',
    this.markedSensitive = false,
    this.stored = false,
  });

  final String name;
  final String value;
  final bool markedSensitive;

  /// Une valeur est déjà dans le coffre. [value] vide la garde.
  final bool stored;

  /// Un nom ou une valeur reconnus comme secrets le sont toujours, quel que
  /// soit le choix de l'utilisateur.
  bool get sensitive =>
      markedSensitive ||
      Redactor.isSensitiveName(name) ||
      Redactor.containsSecret(value);
}

/// Saisie de l'écran d'ajout ou de modification, contrôlée avant d'être
/// enregistrée.
class ServerDraft {
  const ServerDraft({
    this.name = '',
    this.url = '',
    this.transport,
    this.isGateway = false,
    this.headers = const [],
  });

  factory ServerDraft.of(McpServer server) => ServerDraft(
    name: server.name,
    url: '${server.url}',
    transport: server.transport,
    isGateway: server.isGateway,
    headers: [
      for (final MapEntry(:key, :value) in server.headers.entries)
        HeaderDraft(name: key, value: value),
      for (final name in server.secretHeaders)
        HeaderDraft(name: name, markedSensitive: true, stored: true),
    ],
  );

  final String name;
  final String url;
  final McpTransport? transport;
  final bool isGateway;
  final List<HeaderDraft> headers;

  Uri? get parsedUrl {
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
            const {'http', 'https'}.contains(uri.scheme) &&
            uri.host.isNotEmpty
        ? uri.removeFragment()
        : null;
  }

  DraftError? get nameError =>
      name.trim().isEmpty ? DraftError.nameMissing : null;

  DraftError? get urlError {
    final uri = parsedUrl;
    if (uri == null) return DraftError.urlInvalid;
    if (McpServer.urlHoldsSecret(uri)) return DraftError.urlHoldsSecret;
    return UrlPolicy.allows(uri) ? null : DraftError.urlInsecure;
  }

  static final _token = RegExp(r"^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$");
  static final _value = RegExp(r'^[\x20-\x7E\t]*$');

  /// Gérés par l'app : les changer casserait le protocole.
  static const _reserved = {
    'host',
    'accept',
    'connection',
    'content-type',
    'content-length',
    'transfer-encoding',
    'last-event-id',
  };

  DraftError? headerNameError(int index) {
    final name = headers[index].name.trim().toLowerCase();
    if (!_token.hasMatch(name)) return DraftError.headerNameInvalid;
    if (_reserved.contains(name) || name.startsWith('mcp-')) {
      return DraftError.headerNameReserved;
    }
    final first = headers.indexWhere(
      (h) => h.name.trim().toLowerCase() == name,
    );
    return first < index ? DraftError.headerNameDuplicate : null;
  }

  DraftError? headerValueError(int index) {
    final HeaderDraft(:value, :stored) = headers[index];
    if (value.trim().isEmpty) {
      return stored ? null : DraftError.headerValueMissing;
    }
    return _value.hasMatch(value) ? null : DraftError.headerValueInvalid;
  }

  bool get canConnect =>
      urlError == null &&
      Iterable<int>.generate(
        headers.length,
      ).every((i) => headerNameError(i) == null && headerValueError(i) == null);

  bool get isValid => nameError == null && canConnect;

  /// De quoi tester la connexion sans rien enregistrer.
  Future<Result<McpEndpoint>> toEndpoint(
    SecretStore secrets, {
    String? serverId,
  }) async {
    final values = <String, String>{};
    for (final header in headers) {
      var value = header.value.trim();
      if (value.isEmpty && header.stored && serverId != null) {
        switch (await secrets.read(SecretKey.header(serverId, header.name))) {
          case Ok(value: final secret?):
            value = secret.reveal();
          case Ok():
            return const Err(VaultUnreadable());
          case Err(:final failure):
            return Err(failure);
        }
      }
      values[header.name.trim()] = value;
    }
    return Ok(
      McpEndpoint(url: parsedUrl!, transport: transport, headers: values),
    );
  }

  /// Range les secrets dans le coffre et le reste dans la base.
  Future<Result<McpServer>> save(
    ServerRepository servers,
    SecretStore secrets, {
    McpServer? replacing,
  }) async {
    final id = replacing?.id ?? newId();
    final secretNames = <String>{};
    for (final header in headers.where((h) => h.sensitive)) {
      final name = header.name.trim();
      secretNames.add(name);
      if (header.value.trim().isEmpty) continue;
      final written = await secrets.write(
        SecretKey.header(id, name),
        Secret(header.value.trim()),
      );
      if (written case Err(:final failure)) return Err(failure);
    }
    final url = parsedUrl!;
    final McpServer server;
    if (replacing == null) {
      server = McpServer(
        id: id,
        name: name.trim(),
        url: url,
        transport: transport,
        isGateway: isGateway,
        headers: _plainHeaders,
        secretHeaders: secretNames,
      );
    } else {
      server = replacing.copyWith(
        name: name.trim(),
        url: url,
        transport: () => transport,
        detectedTransport: url == replacing.url ? null : () => null,
        isGateway: isGateway,
        headers: _plainHeaders,
        secretHeaders: secretNames,
      );
    }
    if (await servers.save(server) case Err(:final failure)) {
      if (replacing == null) await secrets.deleteServer(id);
      return Err(failure);
    }
    final kept = {for (final name in secretNames) name.toLowerCase()};
    for (final old in replacing?.secretHeaders ?? const <String>{}) {
      if (!kept.contains(old.toLowerCase())) {
        await secrets.delete(SecretKey.header(id, old));
      }
    }
    return Ok(server);
  }

  Map<String, String> get _plainHeaders => {
    for (final header in headers)
      if (!header.sensitive) header.name.trim(): header.value.trim(),
  };
}
