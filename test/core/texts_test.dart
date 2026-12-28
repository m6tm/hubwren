import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/l10n/l10n.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../tools/check_texts.dart';

void main() {
  test('contrôle du dépôt', () async {
    final result = await Process.run('dart', ['run', 'tools/check_texts.dart']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('repère un texte en dur', () {
    for (final source in [
      "Text('Bonjour')",
      "Text(\n  'Bonjour',\n)",
      'Text("Send")',
      "IconButton(tooltip: 'Copier')",
      "InputDecoration(labelText: 'Nom')",
      "final a = 'Une phrase entière';",
      r"Text('$count outils')",
    ]) {
      expect(hardCodedTexts(source), hasLength(1), reason: source);
    }
    expect(hardCodedTexts("a;\nb;\nText('Bonjour')").single.$1, 3);
  });

  test('laisse passer le reste', () {
    for (final source in [
      "import 'package:une/phrase a.dart';",
      "// Text('Bonjour')",
      'Text(l10n.appTitle)',
      r"Text('$a · ${b.c('x')}')",
      "const Key('approval-arguments')",
      "Image.asset('assets/a.png')",
    ]) {
      expect(hardCodedTexts(source), isEmpty, reason: source);
    }
  });

  test('repère une clé ou une variable manquante', () {
    expect(translationProblems('{"a":"x","b":"y"}', '{"a":"x"}'), [
      contains('il manque b'),
    ]);
    expect(translationProblems('{"a":"x"}', '{"a":"x","b":"y"}'), [
      contains('app_fr.arb'),
    ]);
    expect(
      translationProblems('{"a":"{n} outils"}', '{"a":"tools"}'),
      hasLength(1),
    );
    expect(
      translationProblems(
        '{"a":"{n, plural, one{{n} outil} other{{n} outils}}"}',
        '{"a":"{n} tools","@a":{"placeholders":{}}}',
      ),
      isEmpty,
    );
  });

  test('pluriels et dates dans les deux langues', () async {
    await initializeDateFormatting();
    final fr = lookupAppLocalizations(const Locale('fr'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(
      [
        for (final n in [0, 1, 2]) fr.serverToolCount(n),
      ],
      ['aucun outil', '1 outil', '2 outils'],
    );
    expect(
      [
        for (final n in [0, 1, 2]) en.serverToolCount(n),
      ],
      ['no tools', '1 tool', '2 tools'],
    );
    final day = DateTime(2026, 12, 28, 15, 4);
    expect(DateFormat.yMMMd('fr').format(day), '28 déc. 2026');
    expect(DateFormat.yMMMd('en').format(day), 'Dec 28, 2026');
  });
}
