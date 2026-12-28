/// Un outil, désigné sans ambiguïté.
typedef ToolRef = ({String serverId, String serverName, String toolName});

/// Noms d'outils envoyés aux fournisseurs, et retour au nom MCP.
///
/// MCP admet tous les caractères ; les fournisseurs, seulement lettres,
/// chiffres, `_` et `-`, 64 au plus, avec une lettre au début. L'alias s'écrit
/// `<serveur>__<outil>`. Une empreinte s'y ajoute quand ce nom a dû être
/// modifié ou que deux outils auraient le même : l'alias d'un outil ne dépend
/// donc pas de l'ordre de la liste.
class ToolAliases {
  factory ToolAliases(Iterable<ToolRef> tools) {
    final unique = {for (final tool in tools) _key(tool): tool}.values;
    final plain = {for (final tool in unique) _key(tool): _plain(tool)};
    final uses = <String, int>{};
    for (final name in plain.values) {
      uses.update(name, (count) => count + 1, ifAbsent: () => 1);
    }
    final byAlias = <String, ToolRef>{};
    for (final tool in unique) {
      final name = plain[_key(tool)]!;
      final exact =
          uses[name] == 1 &&
          name.length <= maxLength &&
          _clean(tool.toolName) == tool.toolName;
      var alias = name;
      for (var salt = 0; !exact || byAlias.containsKey(alias); salt++) {
        final mark = _fingerprint('${_key(tool)}\u0000$salt');
        final room = maxLength - mark.length - 1;
        alias = '${name.length > room ? name.substring(0, room) : name}_$mark';
        if (!byAlias.containsKey(alias)) break;
      }
      byAlias[alias] = tool;
    }
    return ToolAliases._(byAlias);
  }

  ToolAliases._(Map<String, ToolRef> byAlias)
    : byAlias = Map.unmodifiable(byAlias),
      _aliases = {
        for (final MapEntry(key: alias, value: tool) in byAlias.entries)
          (tool.serverId, tool.toolName): alias,
      };

  static const maxLength = 64;

  final Map<String, ToolRef> byAlias;
  final Map<(String, String), String> _aliases;

  ToolRef? operator [](String alias) => byAlias[alias];

  String? of(String serverId, String toolName) =>
      _aliases[(serverId, toolName)];

  /// Nom à donner à un outil d'une ancienne conversation qui n'est plus
  /// proposé.
  static String retired(String toolName) {
    final name = 'old__${_clean(toolName)}';
    return name.length > maxLength ? name.substring(0, maxLength) : name;
  }

  static String _key(ToolRef tool) => '${tool.serverId}\u0000${tool.toolName}';

  static String _plain(ToolRef tool) {
    final server = _clean(tool.serverName.trim());
    final short = server.length > 24 ? server.substring(0, 24) : server;
    final prefix = short.startsWith(RegExp('[A-Za-z]')) ? short : 's$short';
    return '${prefix}__${_clean(tool.toolName)}';
  }

  static String _clean(String name) =>
      name.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');

  /// FNV-1a sur 32 bits : il s'agit de distinguer des noms, pas de sécurité.
  static String _fingerprint(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
