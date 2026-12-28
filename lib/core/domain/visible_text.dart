import 'dart:convert';

/// Caractères invisibles ou qui changent le sens de lecture. Ils permettraient
/// d'afficher autre chose que ce qui sera envoyé.
final _hidden = RegExp(
  '[\u007f-\u009f\u00ad\u034f\u061c\u115f\u1160\u17b4\u17b5\u180b-\u180e'
  '\u200b-\u200f\u2028-\u202e\u2060-\u206f\u3164\ufe00-\ufe0e\ufeff\uffa0'
  '\ufff0-\ufffb]|[\u{e0000}-\u{e0fff}]',
  unicode: true,
);

String _escape(Match match) => [
  for (final unit in match[0]!.codeUnits)
    '\\u${unit.toRadixString(16).padLeft(4, '0')}',
].join();

/// [value] en JSON lisible, exact : le relire redonne la même valeur. Les
/// caractères trompeurs sont écrits sous forme de code.
String visibleJson(Object? value) =>
    const JsonEncoder.withIndent('  ')
        .convert(value)
        .replaceAllMapped(_hidden, _escape);

/// Texte venu d'un serveur, avec ses caractères invisibles rendus visibles.
String visibleText(String text) => text.replaceAllMapped(_hidden, _escape);
