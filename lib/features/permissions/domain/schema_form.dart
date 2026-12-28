import 'dart:convert';

/// Ce qu'un champ de formulaire sait saisir.
enum FieldKind {
  text,
  number,
  integer,
  boolean,
  choice,
  list,
  object,

  /// Schéma que l'app ne sait pas représenter : saisie en JSON.
  json,
}

enum FieldProblem {
  required,
  notNumber,
  notInteger,
  tooSmall,
  tooBig,
  tooShort,
  tooLong,
  tooFew,
  tooMany,
  pattern,
  format,
  json,
}

typedef FieldError = ({FieldProblem problem, num? limit});

/// Un champ déduit du schéma JSON d'un outil. Le schéma vient du serveur : tout
/// ce qui n'est pas compris donne [FieldKind.json], jamais une erreur.
class SchemaField {
  const SchemaField._({
    required this.name,
    required this.kind,
    this.isRequired = false,
    this.nullable = false,
    this.title,
    this.description,
    this.defaultValue,
    this.choices = const [],
    this.children = const [],
    this.item,
    this.rules = const {},
  });

  factory SchemaField.parse(Map<String, Object?> schema) =>
      _parse('', {'type': 'object', ...schema}, schema, true, const []);

  static const _maxDepth = 8;

  final String name;
  final FieldKind kind;
  final bool isRequired;
  final bool nullable;
  final String? title;
  final String? description;
  final Object? defaultValue;
  final List<Object?> choices;
  final List<SchemaField> children;

  /// Modèle des éléments d'une liste.
  final SchemaField? item;

  /// Schéma d'origine, pour ses contraintes.
  final Map<Object?, Object?> rules;

  static SchemaField _parse(
    String name,
    Object? source,
    Map<String, Object?> root,
    bool isRequired,
    List<String> references,
  ) {
    SchemaField json(Map<Object?, Object?> schema) => SchemaField._(
      name: name,
      kind: FieldKind.json,
      isRequired: isRequired,
      title: _string(schema['title']),
      description: _string(schema['description']),
      defaultValue: schema['default'],
    );
    if (source is! Map) return json(const {});
    var schema = <Object?, Object?>{...source};
    var path = references;
    var nullable = false;

    // Référence locale, puis « X ou null » : les deux formes les plus courantes.
    for (var turn = 0; turn < _maxDepth; turn++) {
      if (schema[r'$ref'] case final String reference) {
        final target = _resolve(root, reference);
        if (target == null ||
            path.contains(reference) ||
            path.length >= _maxDepth) {
          return json(schema);
        }
        path = [...path, reference];
        schema = {...target, ...schema}..remove(r'$ref');
        if (target[r'$ref'] != null) schema[r'$ref'] = target[r'$ref'];
        continue;
      }
      final union = schema['anyOf'] ?? schema['oneOf'];
      if (union is List) {
        final useful = [
          for (final option in union)
            if (option is! Map || option['type'] != 'null') option,
        ];
        if (useful.length != 1 || useful.single is! Map) return json(schema);
        nullable = nullable || useful.length < union.length;
        schema = {...useful.single! as Map, ...schema}
          ..remove('anyOf')
          ..remove('oneOf');
        if ((useful.single! as Map)[r'$ref'] case final reference?) {
          schema[r'$ref'] = reference;
        }
        continue;
      }
      break;
    }
    if (schema.keys.any(
      const {'anyOf', 'oneOf', 'allOf', 'not', 'if', r'$ref'}.contains,
    )) {
      return json(schema);
    }

    var type = schema['type'];
    if (type is List) {
      final types = type.where((t) => t != 'null').toList();
      nullable = nullable || types.length < type.length;
      type = types.length == 1 ? types.single : null;
    }
    final choices = switch (schema) {
      {'enum': final List<Object?> values} => values,
      {'const': final Object value} => [value],
      _ => null,
    };
    SchemaField field(
      FieldKind kind, {
      List<SchemaField> children = const [],
      SchemaField? item,
    }) => SchemaField._(
      name: name,
      kind: kind,
      isRequired: isRequired,
      nullable: nullable,
      title: _string(schema['title']),
      description: _string(schema['description']),
      defaultValue: schema['default'],
      choices: {for (final choice in choices ?? const <Object?>[]) ?choice}
          .toList(),
      children: children,
      item: item,
      rules: schema,
    );

    if (choices != null) {
      return choices.every(
            (c) => c == null || c is String || c is num || c is bool,
          )
          ? field(FieldKind.choice)
          : json(schema);
    }
    final properties = schema['properties'];
    switch (type) {
      case 'string':
        return field(FieldKind.text);
      case 'number':
        return field(FieldKind.number);
      case 'integer':
        return field(FieldKind.integer);
      case 'boolean':
        return field(FieldKind.boolean);
      case 'array' when schema['items'] is Map && schema['prefixItems'] == null:
        return field(
          FieldKind.list,
          item: _parse('item', schema['items'], root, true, path),
        );
      case 'object' when properties is Map || name.isEmpty && path.isEmpty:
        final required = schema['required'];
        return field(
          FieldKind.object,
          children: [
            if (properties is Map)
              for (final MapEntry(:key, :value) in properties.entries)
                _parse(
                  '$key',
                  value,
                  root,
                  required is List && required.contains(key),
                  path,
                ),
          ],
        );
      default:
        return json(schema);
    }
  }

  static String? _string(Object? value) => value is String ? value : null;

  static Map<Object?, Object?>? _resolve(
    Map<String, Object?> root,
    String reference,
  ) {
    if (reference == '#') return root;
    if (!reference.startsWith('#/')) return null;
    Object? current = root;
    for (final part in reference.substring(2).split('/')) {
      if (current is! Map) return null;
      current = current[part.replaceAll('~1', '/').replaceAll('~0', '~')];
    }
    return current is Map ? current : null;
  }
}

/// Ce que l'utilisateur a saisi pour un [SchemaField]. [read] le contrôle et
/// place les erreurs sur les champs concernés.
class FieldInput {
  FieldInput(this.field, [Object? value]) {
    _fill(value ?? field.defaultValue);
  }

  /// Champ laissé vide : absent des paramètres.
  static const absent = Object();

  final SchemaField field;

  /// Saisie des textes, des nombres et du JSON.
  String text = '';

  /// Choix parmi [SchemaField.choices], ou un booléen.
  Object? choice;
  List<FieldInput> items = [];
  Map<String, FieldInput> children = {};
  FieldError? error;

  void _fill(Object? value) {
    switch (field.kind) {
      case FieldKind.text || FieldKind.number || FieldKind.integer:
        text = value == null ? '' : '$value';
      case FieldKind.json:
        text = value == null
            ? ''
            : const JsonEncoder.withIndent('  ').convert(value);
      case FieldKind.boolean:
        choice = value is bool ? value : null;
      case FieldKind.choice:
        choice = field.choices.contains(value)
            ? value
            : field.isRequired && field.choices.length == 1
            ? field.choices.single
            : null;
      case FieldKind.list:
        items = [
          if (value is List)
            for (final item in value) FieldInput(field.item!, item),
        ];
      case FieldKind.object:
        children = {
          for (final child in field.children)
            child.name: FieldInput(
              child,
              value is Map ? value[child.name] : null,
            ),
        };
    }
  }

  void addItem() => items = [...items, FieldInput(field.item!)];

  void removeItem(FieldInput item) => items = [
    for (final other in items)
      if (other != item) other,
  ];

  bool get hasError =>
      error != null ||
      items.any((item) => item.hasError) ||
      children.values.any((child) => child.hasError);

  /// Valeur à envoyer, ou [absent]. À n'utiliser que si [hasError] est faux.
  Object? read() {
    error = null;
    final value = _read();
    if (value == absent && error == null && field.isRequired) {
      if (field.nullable) return null;
      _fail(FieldProblem.required);
    }
    return value;
  }

  void _fail(FieldProblem problem, [num? limit]) =>
      error ??= (problem: problem, limit: limit);

  Object? _read() {
    final rules = field.rules;
    num? rule(String name) => switch (rules[name]) {
      final num limit => limit,
      _ => null,
    };
    switch (field.kind) {
      case FieldKind.text:
        if (text.isEmpty) return absent;
        final length = text.runes.length;
        if (rule('minLength') case final min? when length < min) {
          _fail(FieldProblem.tooShort, min);
        }
        if (rule('maxLength') case final max? when length > max) {
          _fail(FieldProblem.tooLong, max);
        }
        if (!_matches(rules['pattern'], text)) _fail(FieldProblem.pattern);
        if (!_hasFormat(rules['format'], text)) _fail(FieldProblem.format);
        return text;
      case FieldKind.number || FieldKind.integer:
        final written = text.trim().replaceAll(',', '.');
        if (written.isEmpty) return absent;
        final value = field.kind == FieldKind.integer
            ? int.tryParse(written)
            : num.tryParse(written);
        if (value == null || !value.isFinite) {
          _fail(
            field.kind == FieldKind.integer
                ? FieldProblem.notInteger
                : FieldProblem.notNumber,
          );
          return absent;
        }
        if (rule('minimum') case final min? when value < min) {
          _fail(FieldProblem.tooSmall, min);
        }
        if (rule('exclusiveMinimum') case final min? when value <= min) {
          _fail(FieldProblem.tooSmall, min);
        }
        if (rule('maximum') case final max? when value > max) {
          _fail(FieldProblem.tooBig, max);
        }
        if (rule('exclusiveMaximum') case final max? when value >= max) {
          _fail(FieldProblem.tooBig, max);
        }
        return value;
      case FieldKind.boolean || FieldKind.choice:
        return choice ?? absent;
      case FieldKind.json:
        if (text.trim().isEmpty) return absent;
        try {
          return jsonDecode(text);
        } on FormatException {
          _fail(FieldProblem.json);
          return absent;
        }
      case FieldKind.list:
        if (items.isEmpty && !field.isRequired) return absent;
        final values = [for (final item in items) item.read()];
        if (rule('minItems') case final min? when values.length < min) {
          _fail(FieldProblem.tooFew, min);
        }
        if (rule('maxItems') case final max? when values.length > max) {
          _fail(FieldProblem.tooMany, max);
        }
        return values;
      case FieldKind.object:
        final values = <String, Object?>{};
        for (final child in children.values) {
          final value = child.read();
          if (value != absent) values[child.field.name] = value;
        }
        // Un objet facultatif que personne n'a rempli n'est pas une erreur.
        if (!field.isRequired && _isBlank) {
          _clearErrors();
          return absent;
        }
        return values;
    }
  }

  bool get _isBlank =>
      text.trim().isEmpty &&
      choice == null &&
      items.isEmpty &&
      children.values.every((child) => child._isBlank);

  void _clearErrors() {
    error = null;
    for (final child in children.values) {
      child._clearErrors();
    }
  }

  /// Un motif vient du serveur : ceux qui pourraient bloquer l'app sont ignorés,
  /// le serveur les contrôlera lui-même.
  static bool _matches(Object? pattern, String text) {
    if (pattern is! String ||
        pattern.length > 200 ||
        text.length > 1000 ||
        RegExp(r'[+*}]\)*[+*{]|\|.*\)[+*{]').hasMatch(pattern)) {
      return true;
    }
    try {
      return RegExp(pattern, unicode: true).hasMatch(text);
    } on FormatException {
      return true;
    }
  }

  static bool _hasFormat(Object? format, String text) => switch (format) {
    'date' =>
      RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(text) &&
          DateTime.tryParse(text) != null,
    'date-time' => text.contains('T') && DateTime.tryParse(text) != null,
    'email' => RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(text),
    'uri' || 'url' => Uri.tryParse(text)?.hasScheme ?? false,
    'uuid' => RegExp(
      r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
    ).hasMatch(text),
    _ => true,
  };
}
