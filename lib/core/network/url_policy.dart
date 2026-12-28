/// HTTPS partout ; HTTP seulement vers cet appareil ou le réseau local.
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
    if (host == 'localhost' || host.endsWith('.local') || host == '::1') {
      return true;
    }
    final parts = host.split('.').map(int.tryParse).toList();
    if (parts.length != 4 || parts.any((p) => p == null || p < 0 || p > 255)) {
      return false;
    }
    final [a!, b!, _, _] = parts;
    return a == 127 ||
        a == 10 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168) ||
        (a == 169 && b == 254);
  }
}
