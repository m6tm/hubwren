import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tools/check_coverage.dart';
import '../../tools/check_vulnerabilities.dart';

/// Les contrôles de l'intégration continue lisent bien ce qu'ils surveillent.
void main() {
  test('couverture : seul le domaine compte', () {
    const lcov =
        'SF:lib/a/domain/x.dart\nDA:1,3\nDA:2,0\nend_of_record\n'
        'SF:lib/a/data/y.dart\nDA:1,0\nend_of_record\n';
    expect(domainCoverage(lcov), (covered: 1, total: 2));
  });

  test('failles : tous les paquets de pub.dev sont lus', () {
    final lock = File('pubspec.lock').readAsStringSync();
    final packages = lockedPackages(lock);
    expect(packages, hasLength('source: hosted'.allMatches(lock).length));
    expect(packages, contains(('mcp_dart', '2.4.5')));
  });
}
