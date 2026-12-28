/// Forme de [text] pour la recherche : minuscules, sans accents.
///
/// Un caractère en donne toujours exactement un, pour qu'une position trouvée
/// ici vaille aussi dans le texte d'origine.
String foldText(String text) {
  final result = StringBuffer();
  for (final rune in text.runes) {
    if (rune < 0x80) {
      result.writeCharCode(rune >= 0x41 && rune <= 0x5a ? rune + 32 : rune);
      continue;
    }
    final lower = String.fromCharCode(rune).toLowerCase();
    final one = lower.runes.length == 1 ? lower : String.fromCharCode(rune);
    result.write(_plain[one] ?? one);
  }
  return result.toString();
}

final _plain = {
  for (final MapEntry(key: letter, value: accented) in {
    'a': 'àáâãäåā',
    'c': 'çćč',
    'e': 'èéêëēėę',
    'i': 'ìíîïī',
    'n': 'ñń',
    'o': 'òóôõöøō',
    's': 'śš',
    'u': 'ùúûüū',
    'y': 'ýÿ',
    'z': 'źžż',
    // L'apostrophe courbe du clavier et la droite se valent.
    "'": '’',
  }.entries)
    for (final rune in accented.runes) String.fromCharCode(rune): letter,
};
