import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../errors/result.dart';

/// Porte un [AppFailure] à travers le paquet `http` et le SDK MCP, qui ne
/// connaissent que les exceptions. Ne sort pas de la couche de données.
class NetworkException extends http.ClientException {
  NetworkException(this.failure, [Uri? uri]) : super('$failure', uri);

  final AppFailure failure;
}

/// Codes système « réseau injoignable » : Linux et Android, puis iOS.
const _offlineCodes = {100, 101, 50, 51};

/// L'échec correspondant à une erreur réseau, `null` si ce n'en est pas une.
AppFailure? networkFailure(Object error) => switch (error) {
  NetworkException(:final failure) => failure,
  http.RequestAbortedException() => const Cancelled(),
  TimeoutException() => const RequestTimeout(),
  TlsException(:final message) => TlsFailure(message),
  SocketException(:final message, :final osError) =>
    _offlineCodes.contains(osError?.errorCode)
        ? NetworkOffline(message)
        : HostUnreachable(message),
  http.ClientException(:final message) => ConnectionLost(message),
  _ => null,
};
