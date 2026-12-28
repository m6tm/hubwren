import 'dart:convert';
import 'dart:io';

/// Cherche les failles connues des paquets de `pubspec.lock` sur osv.dev. Seuls
/// des noms et versions de paquets publics sont envoyés.
Future<void> main() async {
  final packages = lockedPackages(File('pubspec.lock').readAsStringSync());
  if (packages.isEmpty) {
    stderr.writeln('Aucun paquet lu dans pubspec.lock.');
    exit(1);
  }
  final client = HttpClient();
  final request = await client.postUrl(
    Uri.https('api.osv.dev', '/v1/querybatch'),
  );
  request.headers.contentType = ContentType.json;
  request.write(
    jsonEncode({
      'queries': [
        for (final (name, version) in packages)
          {
            'package': {'name': name, 'ecosystem': 'Pub'},
            'version': version,
          },
      ],
    }),
  );
  final response = await request.close();
  final body = await utf8.decodeStream(response);
  client.close();
  if (response.statusCode != 200) {
    stderr.writeln('osv.dev a répondu ${response.statusCode}.');
    exit(1);
  }
  final results =
      (jsonDecode(body) as Map<String, Object?>)['results']! as List;
  var found = false;
  for (final (index, result) in results.indexed) {
    for (final fault in (result as Map)['vulns'] as List? ?? const []) {
      found = true;
      final (name, version) = packages[index];
      stderr.writeln('$name $version : ${(fault as Map)['id']}');
    }
  }
  if (found) exit(1);
  stdout.writeln('${packages.length} paquets, aucune faille connue.');
}

/// Nom et version des paquets venus de pub.dev.
List<(String, String)> lockedPackages(String lock) => [
  for (final match in RegExp(
    r'^  (\w+):\n(?:    .*\n)*?    source: hosted\n    version: "([^"]+)"',
    multiLine: true,
  ).allMatches(lock))
    (match[1]!, match[2]!),
];
