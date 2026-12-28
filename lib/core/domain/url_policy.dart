/// HTTPS partout ; HTTP seulement vers cet appareil ou le réseau local.
///
/// C'est le vrai contrôle : le réseau de Dart ne passe pas par les réglages
/// natifs d'Android et d'iOS sur le trafic en clair.
abstract final class UrlPolicy {
  static bool allows(Uri uri) {
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) return false;
    return switch (uri.scheme) {
      'https' => true,
      'http' => _isLocal(uri.host.toLowerCase()),
      _ => false,
    };
  }

  static bool _isLocal(String host) {
    if (host == 'localhost' || host.endsWith('.local')) return true;
    if (host.contains(':')) return _isLocalIPv6(host);
    final parts = host.split('.').map(_byte).toList();
    if (parts.length != 4 || parts.contains(null)) return false;
    final [a!, b!, _, _] = parts;
    return a == 127 ||
        a == 10 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168) ||
        (a == 169 && b == 254);
  }

  /// Décimal strict : `010` serait lu en octal par certains systèmes.
  static int? _byte(String part) {
    final value = int.tryParse(part);
    return value != null && value >= 0 && value <= 255 && '$value' == part
        ? value
        : null;
  }

  static bool _isLocalIPv6(String host) {
    try {
      final bytes = Uri.parseIPv6Address(host.split('%').first);
      final loopback = bytes.take(15).every((b) => b == 0) && bytes[15] == 1;
      final linkLocal = bytes[0] == 0xfe && bytes[1] & 0xc0 == 0x80;
      final uniqueLocal = bytes[0] & 0xfe == 0xfc;
      return loopback || linkLocal || uniqueLocal;
    } on FormatException {
      return false;
    }
  }
}
