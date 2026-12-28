import 'dart:io';

/// Part minimale du code de `domain/` que les tests exécutent.
const minimum = 85;

/// Lit `coverage/lcov.info`, écrit par `flutter test --coverage`.
void main() {
  final (:covered, :total) = domainCoverage(
    File('coverage/lcov.info').readAsStringSync(),
  );
  final percent = total == 0 ? 0 : 100 * covered / total;
  stdout.writeln(
    'Domaine : ${percent.toStringAsFixed(1)} % ($covered lignes sur $total), '
    'minimum $minimum %.',
  );
  if (percent < minimum) exit(1);
}

({int covered, int total}) domainCoverage(String lcov) {
  var domain = false;
  var covered = 0;
  var total = 0;
  for (final line in lcov.split('\n')) {
    if (line.startsWith('SF:')) domain = line.contains('/domain/');
    if (!domain || !line.startsWith('DA:')) continue;
    total++;
    if (!line.trim().endsWith(',0')) covered++;
  }
  return (covered: covered, total: total);
}
