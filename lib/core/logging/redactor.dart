/// Masque les secrets dans un texte ou des données JSON.
///
/// C'est un filet de sécurité : la règle première reste de ne jamais confier
/// un secret à un journal.
abstract final class Redactor {
  static const mask = '***';

  static const _fields =
      'authorization|proxy-authorization|x-api-key|api[_-]?key|apikey|'
      'x-goog-api-key|set-cookie|cookie|access_token|refresh_token|id_token|'
      'token|client_secret|secret|password|code|code_verifier';

  /// En-têtes dont la valeur va jusqu'à la fin de la ligne.
  static final _header = RegExp(
    r'\b((?:proxy-)?authorization|x-api-key|x-goog-api-key|api-key|'
    r'(?:set-)?cookie)(\s*[:=]\s*)(?!")[^\r\n"}]+',
    caseSensitive: false,
  );
  static final _jsonField = RegExp(
    '("(?:$_fields)"\\s*:\\s*)"(?:[^"\\\\]|\\\\.)*"?',
    caseSensitive: false,
  );
  static final _parameter = RegExp(
    '(^|[?&#;\\s])($_fields)=[^&#\\s"\']+',
    caseSensitive: false,
  );
  static final _bearer = RegExp(
    r'\b(bearer|basic)\s+[A-Za-z0-9._~+/=-]{6,}',
    caseSensitive: false,
  );
  static final _knownKey = RegExp(
    r'\b(?:sk-[A-Za-z0-9_-]{6,}|AIza[A-Za-z0-9_-]{6,}|AQ\.[A-Za-z0-9_-]{6,}|gh[pousr]_[A-Za-z0-9]{6,}|'
    r'github_pat_[A-Za-z0-9_]{6,}|xox[a-z]-[A-Za-z0-9-]{6,})',
  );

  /// Nom d'en-tête, de champ ou de paramètre qui annonce un secret.
  static final _sensitiveName = RegExp(
    r'auth|cookie|secret|passw|token|credential|session|'
    r'(?:^|[_-])key$|api[_-]?key',
    caseSensitive: false,
  );

  static String text(String input) => input
      .replaceAllMapped(_jsonField, (m) => '${m[1]}"$mask"')
      .replaceAllMapped(_header, (m) => '${m[1]}${m[2]}$mask')
      .replaceAllMapped(_parameter, (m) => '${m[1]}${m[2]}=$mask')
      .replaceAllMapped(_bearer, (m) => '${m[1]} $mask')
      .replaceAll(_knownKey, mask);

  /// Copie de [value] où les champs au nom sensible et les secrets reconnus
  /// sont masqués.
  static Object? json(Object? value) => switch (value) {
    final String s => text(s),
    final List<Object?> list => [for (final item in list) json(item)],
    final Map<Object?, Object?> map => <String, Object?>{
      for (final MapEntry(:key, :value) in map.entries)
        '$key': value != null && isSensitiveName('$key') ? mask : json(value),
    },
    _ => value,
  };

  static bool isSensitiveName(String name) => _sensitiveName.hasMatch(name);

  static bool containsSecret(String value) => text(value) != value;
}
