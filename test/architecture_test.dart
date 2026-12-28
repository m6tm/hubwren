import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/app_info.dart';

void main() {
  final files = {
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        file.path: file.readAsStringSync(),
  };

  Iterable<String> imports(String source) => RegExp(
    r'''^(?:import|export)\s+['"]([^'"]+)''',
    multiLine: true,
  ).allMatches(source).map((m) => m[1]!);

  /// Fichiers de [where] dont un import correspond à [forbidden].
  List<String> offenders(Pattern where, RegExp forbidden) => [
    for (final MapEntry(key: path, value: source) in files.entries)
      if (path.contains(where))
        for (final import in imports(source))
          if (import.contains(forbidden)) '$path → $import',
  ];

  test('domain/ reste en Dart pur', () {
    expect(files.keys.where((p) => p.contains('/domain/')), isNotEmpty);
    expect(
      offenders(
        '/domain/',
        RegExp(
          '^dart:(?:io|ui)|^package:(?!collection/|meta/)|'
          '/(?:data|presentation|storage|network|app)/',
        ),
      ),
      isEmpty,
    );
  });

  test('un écran passe par les ports, jamais par une implémentation', () {
    expect(
      offenders(
        '/presentation/',
        RegExp(
          '/data/|data_providers|/storage/|package:(?:drift|mcp_dart|http)/',
        ),
      ),
      isEmpty,
    );
  });

  test('le SDK MCP reste dans la couche de données des serveurs', () {
    final outside = offenders(
      'lib/',
      RegExp('^package:mcp_dart/'),
    ).where((o) => !o.startsWith('lib/features/servers/data/'));
    expect(outside, isEmpty);
  });

  test('mcp_dart a une version exacte : chaque mise à jour se décide', () {
    final exact = RegExp(r'^  mcp_dart: \d+\.\d+\.\d+$', multiLine: true);
    expect(File('pubspec.yaml').readAsStringSync(), matches(exact));
    expect('  mcp_dart: ^2.4.5', isNot(matches(exact)));
  });

  test('un seul endroit exécute les outils', () {
    expect(
      [
        for (final MapEntry(key: path, value: source) in files.entries)
          if (source.contains(RegExp(r'\.callTool\b')) &&
              !path.startsWith('lib/features/servers/data/'))
            path,
      ],
      ['lib/features/permissions/domain/tool_executor.dart'],
    );
  });

  test('ni mesure d’audience ni rapport de plantage', () {
    expect(
      File('pubspec.lock').readAsStringSync(),
      isNot(
        matches(
          RegExp(
            r'^  \w*(?:analytics|crashlytics|sentry|firebase|mixpanel|amplitude|'
            r'datadog|bugsnag|posthog)\w*:',
            multiLine: true,
          ),
        ),
      ),
    );
  });

  test('version identique dans le code et pubspec.yaml', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('\nversion: $appVersion+'),
    );
  });
}
