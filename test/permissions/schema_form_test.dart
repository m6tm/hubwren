import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/features/permissions/domain/schema_form.dart';

void main() {
  SchemaField property(Map<String, Object?> schema, {bool required = false}) =>
      SchemaField.parse({
        'properties': {'x': schema},
        if (required) 'required': ['x'],
      }).children.single;

  FieldProblem? problem(
    Map<String, Object?> schema,
    String text, {
    bool required = false,
  }) {
    final input = FieldInput(property(schema, required: required))..text = text;
    input.read();
    return input.error?.problem;
  }

  test('schéma riche du serveur de test', () {
    final root = SchemaField.parse({
      'type': 'object',
      'properties': {
        'destination': {'type': 'string', 'description': 'Ville'},
        'travellers': {'type': 'integer', 'minimum': 1, 'maximum': 9},
        'budget': {'type': 'number', 'minimum': 0},
        'flexible_dates': {'type': 'boolean'},
        'transport': {
          'type': 'string',
          'enum': ['train', 'avion', 'bus'],
        },
        'hotel': {
          'type': 'object',
          'properties': {
            'stars': {'type': 'integer'},
            'breakfast': {'type': 'boolean'},
          },
          'required': ['stars'],
        },
        'activities': {
          'type': 'array',
          'items': {'type': 'string'},
        },
      },
      'required': ['destination', 'travellers', 'transport'],
    });
    expect(root.children.map((c) => c.kind), [
      FieldKind.text,
      FieldKind.integer,
      FieldKind.number,
      FieldKind.boolean,
      FieldKind.choice,
      FieldKind.object,
      FieldKind.list,
    ]);
    final input = FieldInput(root)..read();
    expect(input.hasError, true);
    expect(input.children['hotel']!.hasError, false, reason: 'facultatif');
    input.children['destination']!.text = 'Brest';
    input.children['travellers']!.text = '2';
    input.children['budget']!.text = '99,5';
    input.children['transport']!.choice = 'train';
    input.children['activities']!
      ..addItem()
      ..items.single.text = 'voile';
    expect(input.read(), {
      'destination': 'Brest',
      'travellers': 2,
      'budget': 99.5,
      'transport': 'train',
      'activities': ['voile'],
    });
    expect(input.hasError, false);
    input.children['hotel']!.children['breakfast']!.choice = true;
    input.read();
    expect(input.children['hotel']!.children['stars']!.hasError, true);
  });

  test('formes courantes : null, référence, constante, défaut', () {
    expect(
      property({
        'anyOf': [
          {'type': 'integer'},
          {'type': 'null'},
        ],
        'default': null,
      }).kind,
      FieldKind.integer,
    );
    expect(
      property({
        'type': ['string', 'null'],
      }).nullable,
      true,
    );
    final root = SchemaField.parse({
      r'$defs': {
        'Color': {
          'enum': ['r', 'g'],
        },
      },
      'properties': {
        'c': {r'$ref': r'#/$defs/Color', 'description': 'Couleur'},
        'k': {'const': 'v1'},
        'n': {'type': 'integer', 'default': 10},
      },
      'required': ['k'],
    });
    expect(root.children.first.kind, FieldKind.choice);
    expect(root.children.first.description, 'Couleur');
    expect(FieldInput(root).read(), {'k': 'v1', 'n': 10});
  });

  test('irreprésentable : JSON, jamais une erreur', () {
    for (final schema in <Map<String, Object?>>[
      {
        'oneOf': [
          {'type': 'string'},
          {'type': 'integer'},
        ],
      },
      {'type': 'object', 'additionalProperties': true},
      {'type': 'array'},
      {r'$ref': '#/nulle/part'},
      {r'$ref': 'https://x.example/schema'},
      {'type': 'machin'},
      {},
      {'type': 42, 'enum': 'non'},
    ]) {
      expect(property(schema).kind, FieldKind.json, reason: '$schema');
    }
    final tree = SchemaField.parse({
      r'$defs': {
        'Node': {
          'type': 'object',
          'properties': {
            'child': {r'$ref': r'#/$defs/Node'},
          },
        },
      },
      'properties': {
        'root': {r'$ref': r'#/$defs/Node'},
      },
    });
    expect(tree.children.single.children.single.kind, FieldKind.json);
    expect(
      SchemaField.parse({
        'anyOf': [
          {'type': 'object'},
          {'type': 'object'},
        ],
      }).kind,
      FieldKind.json,
    );
    expect(SchemaField.parse({'properties': 'non'}).children, isEmpty);
  });

  test('contraintes', () {
    const text = {'type': 'string', 'minLength': 2, 'maxLength': 3};
    expect(problem(text, 'a'), FieldProblem.tooShort);
    expect(problem(text, 'abcd'), FieldProblem.tooLong);
    expect(problem(text, 'ab'), isNull);
    expect(problem(text, ''), isNull);
    expect(problem(text, '', required: true), FieldProblem.required);
    const number = {'type': 'integer', 'minimum': 1, 'exclusiveMaximum': 5};
    expect(problem(number, '0'), FieldProblem.tooSmall);
    expect(problem(number, '5'), FieldProblem.tooBig);
    expect(problem(number, '1.5'), FieldProblem.notInteger);
    expect(problem(const {'type': 'number'}, 'x'), FieldProblem.notNumber);
    expect(
      problem(const {'type': 'string', 'pattern': r'^\d{3}$'}, '12'),
      FieldProblem.pattern,
    );
    for (final (format, good, bad) in [
      ('date', '2026-02-01', '1/2/26'),
      ('date-time', '2026-02-01T10:00:00Z', '2026-02-01'),
      ('email', 'a@b.fr', 'ab'),
      ('uri', 'https://a.fr', 'a.fr'),
    ]) {
      final schema = {'type': 'string', 'format': format};
      expect(problem(schema, good), isNull);
      expect(problem(schema, bad), FieldProblem.format);
    }
    expect(problem(const {}, '{'), FieldProblem.json);
  });

  test('un motif piégé ne bloque pas l’app', () {
    final watch = Stopwatch()..start();
    for (final pattern in [r'^(a+)+$', r'^(a|a)*$', r'(a*)*b', '(']) {
      problem({'type': 'string', 'pattern': pattern}, '${'a' * 40}!');
    }
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  // Relevés par tools/list sur des serveurs publiés : filesystem, memory,
  // everything, sequential-thinking et Notion.
  group('schémas de vrais serveurs', () {
    final servers = jsonDecode(
      File('test/permissions/real_schemas.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    var fields = 0;
    var raw = 0;
    for (final MapEntry(key: server, value: tools as Map<String, dynamic>)
        in servers.entries) {
      for (final MapEntry(key: tool, value: schema) in tools.entries) {
        test('$server / $tool', () {
          final source = (schema as Map).cast<String, Object?>();
          final root = SchemaField.parse(source);
          expect(root.kind, FieldKind.object);
          final names = ((source['properties'] as Map?) ?? const {}).keys;
          expect(root.children.map((f) => f.name), names);
          final needed = (source['required'] as List?) ?? const [];
          expect(
            root.children.where((f) => f.isRequired).map((f) => f.name).toSet(),
            needed.toSet(),
          );
          fields += root.children.length;
          raw += root.children.where((f) => f.kind == FieldKind.json).length;
          FieldInput(root).read();
        });
      }
    }
    test('la plupart des champs ont une vraie saisie', () {
      expect(fields, greaterThan(100));
      expect(raw / fields, lessThan(0.2), reason: '$raw sur $fields');
    });
  });
}
