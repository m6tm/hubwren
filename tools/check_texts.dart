import 'dart:convert';
import 'dart:io';

/// Contrôle les textes : aucun en dur dans les écrans, mêmes clés et mêmes
/// variables dans chaque langue. `dart run tools/check_texts.dart`
void main() {
  final problems = [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          !file.path.contains('/l10n/') &&
          (file.path.contains('/presentation/') ||
              file.path.startsWith('lib/app/')))
        for (final (line, text) in hardCodedTexts(file.readAsStringSync()))
          '${file.path}:$line : texte en dur : $text',
    ...translationProblems(
      File('lib/core/l10n/app_fr.arb').readAsStringSync(),
      File('lib/core/l10n/app_en.arb').readAsStringSync(),
    ),
  ];
  problems.forEach(stderr.writeln);
  if (problems.isNotEmpty) exit(1);
  stdout.writeln('Textes : rien à signaler.');
}

final _comment = RegExp(r'^\s*//.*$|\s//\s.*$', multiLine: true);
final _directive = RegExp('''^(?:import|export|part)[^;]*;''', multiLine: true);
final _literal = RegExp(
  r"'''[\s\S]*?'''"
  r'|"""[\s\S]*?"""'
  r"|(?<!\w)r'[^'\n]*'"
  r"|'(?:\\.|\$\{(?:[^{}]|\{[^{}]*\})*\}|[^'\\\n])*'"
  r'|"(?:\\.|\$\{(?:[^{}]|\{[^{}]*\})*\}|[^"\\\n])*"',
);

/// Là où une chaîne s'affiche ou se lit à voix haute.
final _shown = RegExp(
  r'(?:Text(?:Span)?\(\s*(?:text:\s*)?'
  r'|\b(?:label|labelText|title|subtitle|message|tooltip|hintText|helperText'
  r'|errorText|semanticLabel|semanticsLabel|actionLabel|body|hint):\s*)$',
);
final _word = RegExp(r'\p{L}{2,}', unicode: true);
final _sentence = RegExp(r"\p{L}{2,}['’]?[ ,]+\p{L}+|[À-ÿ]", unicode: true);

/// Numéro de ligne et contenu des textes visibles écrits dans [source]. Repère
/// une chaîne montrée directement, et toute chaîne qui ressemble à une phrase.
List<(int, String)> hardCodedTexts(String source) {
  String blank(Match m) => m[0]!.replaceAll(RegExp(r'[^\n]'), ' ');
  final code = source
      .replaceAllMapped(_directive, blank)
      .replaceAllMapped(_comment, blank);
  return [
    for (final match in _literal.allMatches(code))
      if (!match[0]!.startsWith('r'))
        if (_visiblePart(match[0]!) case final text
            when _sentence.hasMatch(text) ||
                _word.hasMatch(text) &&
                    _shown.hasMatch(code.substring(0, match.start)))
          ('\n'.allMatches(code.substring(0, match.start)).length + 1, text),
  ];
}

/// Le littéral sans ses guillemets ni ses variables.
String _visiblePart(String literal) => literal
    .replaceAll(RegExp(r'\$\{(?:[^{}]|\{[^{}]*\})*\}|\$\w+'), '')
    .replaceAll(RegExp('^[\'"]+|[\'"]+\$'), '');

/// Clés absentes d'une langue, et variables qui diffèrent.
List<String> translationProblems(String french, String english) {
  Map<String, Set<String>> read(String source) => {
    for (final MapEntry(:key, :value)
        in (jsonDecode(source) as Map<String, Object?>).entries)
      if (!key.startsWith('@'))
        key: {
          for (final match in RegExp(r'\{(\w+)\s*[,}]').allMatches('$value'))
            match[1]!,
        },
  };
  final fr = read(french);
  final en = read(english);
  return [
    for (final key in fr.keys)
      if (!en.containsKey(key)) 'app_en.arb : il manque $key',
    for (final key in en.keys)
      if (!fr.containsKey(key)) 'app_fr.arb : il manque $key',
    for (final MapEntry(:key, :value) in fr.entries)
      if (en[key] case final other?
          when value.difference(other).isNotEmpty ||
              other.difference(value).isNotEmpty)
        '$key : variables différentes, $value et $other',
  ];
}
