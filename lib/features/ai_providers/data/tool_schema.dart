import 'http_llm_provider.dart';

const _maxDepth = 16;

/// Pour Claude et OpenAI, qui acceptent presque tout JSON Schema : la racine
/// doit être un objet, sans choix entre plusieurs formes, et chaque tableau doit
/// dire ce qu'il contient.
Json objectRootSchema(Json schema) {
  final properties = <String, Object?>{};
  final root = {...schema};
  for (final keyword in ['allOf', 'anyOf', 'oneOf']) {
    if (root.remove(keyword) case final List<Object?> branches) {
      for (final branch in branches) {
        if (_deref(branch, schema) case {'properties': final Json more}) {
          properties.addAll(more);
        }
      }
    }
  }
  if (root['properties'] case final Json own) properties.addAll(own);
  root
    ..remove('enum')
    ..remove('not')
    ..remove(r'$schema')
    ..['type'] = 'object'
    ..['properties'] = properties;
  return _completeArrays(root, 0)! as Json;
}

Object? _completeArrays(Object? node, int depth) => switch (node) {
  final Json map when depth < 64 => {
    for (final MapEntry(:key, :value) in map.entries)
      key: _completeArrays(value, depth + 1),
    if (map['type'] == 'array' &&
        !map.containsKey('items') &&
        !map.containsKey('prefixItems'))
      'items': const <String, Object?>{},
  },
  final List<Object?> list => [
    for (final item in list) _completeArrays(item, depth + 1),
  ],
  _ => node,
};

/// Pour Gemini, qui refuse toute la demande si un mot-clé lui est inconnu.
/// Seul un sous-ensemble d'OpenAPI est gardé. `null` pour un outil sans
/// paramètre.
Json? geminiSchema(Json schema) {
  final result = _gemini(objectRootSchema(schema), schema, const {}, 0);
  final properties = result['properties'];
  return properties is Json && properties.isNotEmpty ? result : null;
}

Json _gemini(Object? node, Json root, Set<String> seen, int depth) {
  final reference = node is Json ? node[r'$ref'] : null;
  // Un schéma récursif s'arrête à sa première répétition.
  if (depth > _maxDepth || seen.contains(reference)) {
    return {'type': 'OBJECT'};
  }
  final path = {...seen, if (reference is String) reference};
  final source = _deref(node, root);
  Json convert(Object? child) => _gemini(child, root, path, depth + 1);

  final merged = {...source};
  if (merged.remove('allOf') case final List<Object?> parts) {
    for (final part in parts) {
      final more = _deref(part, root);
      merged.addAll({
        for (final MapEntry(:key, :value) in more.entries)
          if (key != 'properties' && key != 'required')
            if (!merged.containsKey(key)) key: value,
        'properties': {
          if (more['properties'] case final Json p) ...p,
          if (merged['properties'] case final Json p) ...p,
        },
        'required': [
          if (merged['required'] case final List<Object?> r) ...r,
          if (more['required'] case final List<Object?> r) ...r,
        ],
      });
    }
    if (merged['properties'] case final Json p when p.isEmpty) {
      merged
        ..remove('properties')
        ..remove('required');
    }
  }

  var nullable = merged['nullable'] == true;
  final branches = [
    if (merged['anyOf'] case final List<Object?> any) ...any,
    if (merged['oneOf'] case final List<Object?> one) ...one,
    if (merged['type'] case final List<Object?> types)
      for (final type in types) {...merged, 'type': type},
  ];
  final useful = [
    for (final branch in branches)
      if (_deref(branch, root)['type'] == 'null')
        ...() {
          nullable = true;
          return const <Object?>[];
        }()
      else
        branch,
  ];
  final description = merged['description'];
  Json common(Json result) => {
    ...result,
    if (description is String) 'description': description,
    if (nullable) 'nullable': true,
  };
  if (useful.length == 1) {
    final only = _deref(useful.single, root);
    return common(
      convert({
        ...only,
        if (only[r'$ref'] == null && useful.single is Json)
          r'$ref': ?(useful.single! as Json)[r'$ref'],
      }),
    );
  }
  if (useful.length > 1) {
    return common({
      'anyOf': [for (final branch in useful) convert(branch)],
    });
  }

  final values = [
    if (merged.containsKey('const')) merged['const'],
    if (merged['enum'] case final List<Object?> list) ...list,
  ];
  if (values.contains(null)) nullable = true;
  final type = _type(merged, values);
  final result = <String, Object?>{'type': type};
  final notes = <String>[];
  final choices = {
    for (final value in values)
      if (value != null && value != '') '$value',
  };
  if (choices.isNotEmpty) {
    // `enum` n'existe que pour les textes.
    if (type == 'STRING') {
      result['enum'] = [...choices];
    } else {
      notes.add('Valeurs : ${choices.join(', ')}');
    }
  }
  void keep(String key, {bool Function(Object value)? when}) {
    if (merged[key] case final value? when when?.call(value) ?? true) {
      result[key] = value;
    }
  }

  switch (type) {
    case 'OBJECT':
      if (merged['properties'] case final Json properties
          when properties.isNotEmpty) {
        result['properties'] = {
          for (final MapEntry(:key, :value) in properties.entries)
            key: convert(value),
        };
        final required = {
          if (merged['required'] case final List<Object?> names)
            for (final name in names)
              if (properties.containsKey(name)) name,
        };
        if (required.isNotEmpty) result['required'] = [...required];
      }
    case 'ARRAY':
      final items = switch (merged['items'] ?? merged['prefixItems']) {
        final List<Object?> tuple => tuple.firstOrNull,
        final other => other,
      };
      result['items'] = items is Json && items.isNotEmpty
          ? convert(items)
          : {'type': 'STRING'};
      keep('minItems', when: (v) => v is int);
      keep('maxItems', when: (v) => v is int);
    case 'NUMBER' || 'INTEGER':
      keep('minimum', when: (v) => v is num);
      keep('maximum', when: (v) => v is num);
      keep(
        'format',
        when: const {'float', 'double', 'int32', 'int64'}.contains,
      );
    case 'STRING':
      keep('format', when: (v) => v == 'date-time');
      if (merged['pattern'] case final String pattern) {
        notes.add('Format : $pattern');
      }
  }
  return {
    ...common(result),
    if (notes.isNotEmpty)
      'description': [
        if (description is String) description,
        ...notes,
      ].join('\n'),
  };
}

String _type(Json schema, List<Object?> values) => switch (schema['type']) {
  'object' => 'OBJECT',
  'array' => 'ARRAY',
  'number' => 'NUMBER',
  'integer' => 'INTEGER',
  'boolean' => 'BOOLEAN',
  'string' => 'STRING',
  _ when schema.containsKey('properties') => 'OBJECT',
  _ when schema.containsKey('items') => 'ARRAY',
  _ when values.isNotEmpty && values.every((v) => v is int) => 'INTEGER',
  _ when values.isNotEmpty && values.every((v) => v is num) => 'NUMBER',
  _ when values.isNotEmpty && values.every((v) => v is bool) => 'BOOLEAN',
  _ => 'STRING',
};

/// Remplace `$ref` par ce qu'il désigne. Les mots-clés voisins priment.
Json _deref(Object? node, Json root) {
  var current = node is Json ? node : const <String, Object?>{};
  for (var hops = 0; hops < 8; hops++) {
    final reference = current[r'$ref'];
    if (reference is! String) return current;
    Object? target = root;
    final parts = reference.startsWith('#')
        ? reference.substring(1).split('/').skip(1)
        : const ['\u0000'];
    for (final part in parts) {
      final name = Uri.decodeComponent(part)
          .replaceAll('~1', '/')
          .replaceAll('~0', '~');
      target = target is Json ? target[name] : null;
    }
    current = {
      if (target is Json) ...target,
      for (final MapEntry(:key, :value) in current.entries)
        if (key != r'$ref') key: value,
    };
  }
  return {...current}..remove(r'$ref');
}
