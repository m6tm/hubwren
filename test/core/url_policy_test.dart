import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/network/url_policy.dart';

void main() {
  const allowed = [
    'https://example.com/mcp',
    'http://localhost:3000/mcp',
    'http://127.0.0.1/mcp',
    'http://10.1.2.3/mcp',
    'http://172.16.0.1/mcp',
    'http://192.168.1.20:3000/mcp',
    'http://macbook.local/mcp',
  ];
  const refused = [
    'http://example.com/mcp',
    'http://172.32.0.1/mcp',
    'http://192.168.1.20.example.com/mcp',
    'http://10.evil.com/mcp',
    'https://user:pass@example.com/mcp',
    'ftp://example.com',
    'example.com/mcp',
  ];
  for (final url in allowed) {
    test('accepte $url', () => expect(UrlPolicy.allows(Uri.parse(url)), true));
  }
  for (final url in refused) {
    test('refuse $url', () => expect(UrlPolicy.allows(Uri.parse(url)), false));
  }
}
