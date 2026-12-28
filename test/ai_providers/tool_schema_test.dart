import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/features/ai_providers/data/tool_schema.dart';

void main() {
  test('sans paramètre', () {
    expect(objectRootSchema(const {}), {
      'type': 'object',
      'properties': <String, Object?>{},
    });
    expect(geminiSchema(const {'type': 'object'}), isNull);
  });

  test('racine à plusieurs formes : tous les champs, aucun obligatoire', () {
    final schema = objectRootSchema({
      r'$schema': 'x',
      'anyOf': [
        {
          'properties': {
            'a': {'type': 'array'},
          },
        },
        {r'$ref': r'#/$defs/B'},
      ],
      r'$defs': {
        'B': {
          'properties': {
            'b': {'type': 'string'},
          },
        },
      },
    });
    expect(schema['properties'], {
      'a': {'type': 'array', 'items': <String, Object?>{}},
      'b': {'type': 'string'},
    });
    expect(schema, isNot(contains('anyOf')));
  });

  test('Gemini : mots-clés inconnus traduits ou retirés', () {
    final schema = geminiSchema({
      'type': 'object',
      'additionalProperties': false,
      'required': ['who', 'absent'],
      'properties': {
        'who': {r'$ref': r'#/$defs/Person', 'description': 'Qui'},
        'level': {
          'type': ['integer', 'null'],
          'exclusiveMinimum': 0,
          'enum': [1, 2],
        },
        'kind': {'const': 'note'},
        'either': {
          'oneOf': [
            {'type': 'string'},
            {'type': 'number'},
          ],
        },
        'maybe': {
          'anyOf': [
            {'type': 'string', 'format': 'email'},
            {'type': 'null'},
          ],
          'description': 'Peut-être',
        },
        'tags': {'type': 'array'},
        'both': {
          'allOf': [
            {
              'properties': {
                'x': {'type': 'string'},
              },
            },
            {
              'properties': {
                'y': {'type': 'boolean'},
              },
              'required': ['y'],
            },
          ],
        },
      },
      r'$defs': {
        'Person': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string', 'pattern': '^A'},
            'parent': {r'$ref': r'#/$defs/Person'},
          },
        },
      },
    });
    expect(schema, {
      'type': 'OBJECT',
      'required': ['who'],
      'properties': {
        'who': {
          'type': 'OBJECT',
          'description': 'Qui',
          'properties': {
            'name': {'type': 'STRING', 'description': 'Format : ^A'},
            'parent': {'type': 'OBJECT'},
          },
        },
        'level': {
          'type': 'INTEGER',
          'nullable': true,
          'description': 'Valeurs : 1, 2',
        },
        'kind': {
          'type': 'STRING',
          'enum': ['note'],
        },
        'either': {
          'anyOf': [
            {'type': 'STRING'},
            {'type': 'NUMBER'},
          ],
        },
        'maybe': {
          'type': 'STRING',
          'description': 'Peut-être',
          'nullable': true,
        },
        'tags': {
          'type': 'ARRAY',
          'items': {'type': 'STRING'},
        },
        'both': {
          'type': 'OBJECT',
          'properties': {
            'x': {'type': 'STRING'},
            'y': {'type': 'BOOLEAN'},
          },
          'required': ['y'],
        },
      },
    });
  });

  test('Gemini : récursion par choix ou références croisées, sans boucle', () {
    final schema = geminiSchema({
      'type': 'object',
      'properties': {
        'tree': {r'$ref': r'#/$defs/A'},
        'broken': {r'$ref': 'https://ailleurs.example/x'},
      },
      r'$defs': {
        'A': {
          'anyOf': [
            {'type': 'string'},
            {
              'type': 'array',
              'items': {r'$ref': r'#/$defs/A'},
            },
          ],
        },
      },
    });
    expect('$schema'.length, lessThan(2000));
  });
}
