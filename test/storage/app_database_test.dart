import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Migrator;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/domain/secret.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/logging/redactor.dart';
import 'package:hubwren/core/storage/app_database.dart';
import 'package:hubwren/features/ai_providers/data/drift_ai_provider_repository.dart';
import 'package:hubwren/features/ai_providers/domain/ai_provider_config.dart';
import 'package:hubwren/features/ai_providers/domain/llm_model.dart';
import 'package:hubwren/features/chat/data/drift_conversation_repository.dart';
import 'package:hubwren/features/chat/data/drift_message_repository.dart';
import 'package:hubwren/features/chat/domain/conversation.dart';
import 'package:hubwren/features/chat/domain/message.dart';
import 'package:hubwren/features/permissions/data/drift_action_log_repository.dart';
import 'package:hubwren/features/permissions/data/drift_tool_rule_repository.dart';
import 'package:hubwren/features/permissions/domain/action_log.dart';
import 'package:hubwren/features/permissions/domain/tool_rule.dart';
import 'package:hubwren/features/servers/data/drift_server_repository.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';
import 'package:hubwren/features/servers/domain/server_catalog.dart';
import 'package:hubwren/features/settings/data/drift_settings_repository.dart';

import '../support/fakes.dart';
import 'generated/schema.dart';

/// Une version suivante fictive, pour éprouver le mécanisme de migration.
class FutureDatabase extends AppDatabase {
  FutureDatabase(super.executor, {this.fails = false});

  final bool fails;

  @override
  int get schemaVersion => super.schemaVersion + 1;

  @override
  Map<int, Future<void> Function(Migrator)> get steps => {
    ...super.steps,
    schemaVersion: (m) async {
      await customStatement(
        "ALTER TABLE servers ADD COLUMN note TEXT NOT NULL DEFAULT 'vide'",
      );
      if (fails) throw StateError('panne en pleine migration');
    },
  };
}

void main() {
  final day = DateTime.utc(2026, 12, 28, 9, 30, 0, 123, 456);
  late AppDatabase db;
  late FakeSecretStore secrets;
  late DriftServerRepository servers;
  late DriftConversationRepository conversations;
  late DriftMessageRepository messages;
  late DriftToolRuleRepository rules;
  late DriftActionLogRepository log;

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw TestFailure('$failure'),
  };

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    secrets = FakeSecretStore();
    servers = DriftServerRepository(db, secrets);
    conversations = DriftConversationRepository(db);
    messages = DriftMessageRepository(db);
    rules = DriftToolRuleRepository(db);
    log = DriftActionLogRepository(db);
  });
  tearDown(() => db.close());

  McpServer server(String id, {String? name}) => McpServer(
    id: id,
    name: name ?? id,
    url: Uri.parse('https://a.example/mcp?x=1'),
    transport: McpTransport.sse,
    isGateway: true,
    headers: const {'X-Lang': 'fr'},
    secretHeaders: const {'X-Api-Key'},
    status: ServerStatus.connected,
    statusAt: day,
  );
  Conversation conversation(String id, {String title = '', int minutes = 0}) =>
      Conversation(
        id: id,
        title: title,
        createdAt: day,
        updatedAt: day.add(Duration(minutes: minutes)),
      );
  ToolRule rule(String serverId, [ToolDecision d = ToolDecision.block]) =>
      ToolRule(
        serverId: serverId,
        toolName: 'create_note',
        decision: d,
        createdAt: day,
        toolFingerprint: 'abc',
      );
  ActionLogEntry entry(String id, {int minutes = 0}) => ActionLogEntry(
    id: id,
    serverId: 's1',
    serverName: 'Notes',
    toolName: 'create_note',
    arguments: const {
      'title': 'Pain',
      'password': 'S3cr3tValeur42',
      'note': 'clé sk-S3cr3tValeur42',
    },
    origin: ActionOrigin.model,
    state: ToolCallState.done,
    startedAt: day.add(Duration(minutes: minutes)),
    result: 'token=S3cr3tValeur42',
    duration: const Duration(milliseconds: 42),
  );

  test('serveurs : créer, lire, trier, modifier, supprimer', () async {
    ok(await servers.save(server('s1', name: 'beta')));
    ok(await servers.save(server('s2', name: 'Alpha')));
    expect(ok(await servers.find('s1')), server('s1', name: 'beta'));
    expect((await servers.watchAll().first).map((s) => s.id), ['s2', 's1']);
    final off = server('s1').copyWith(enabled: false, transport: () => null);
    ok(await servers.save(off));
    expect(ok(await servers.find('s1')), off);
    ok(await servers.delete('s1'));
    expect(ok(await servers.find('s1')), isNull);
  });

  test(
    'supprimer un serveur : règles et secrets partent, le journal reste',
    () async {
      ok(await servers.save(server('s1')));
      ok(await servers.save(server('s2')));
      ok(await rules.save(rule('s1')));
      ok(await rules.save(rule('s2')));
      ok(await log.save(entry('l1')));
      ok(
        await conversations.save(
          conversation('c1').copyWith(activeServerIds: {'s1', 's2'}),
        ),
      );
      secrets.values[SecretKey.oauthAccess('s1')] = const Secret('x');

      // Coffre en panne : rien n'est supprimé.
      secrets.failure = const VaultUnavailable();
      expect(await servers.delete('s1'), isA<Err<void>>());
      expect(ok(await servers.find('s1')), isNotNull);

      secrets.failure = null;
      ok(await servers.delete('s1'));
      expect(secrets.values, isEmpty);
      expect((await rules.watchAll().first).single.serverId, 's2');
      expect(ok(await conversations.find('c1'))!.activeServerIds, {'s2'});
      expect(await log.watch().first, hasLength(1));
    },
  );

  test('état de la connexion et contenu connu', () async {
    ok(await servers.save(server('s1')));
    const catalog = ServerCatalog(
      tools: [
        McpTool(
          name: 'a',
          title: 'A',
          inputSchema: {
            'required': ['x'],
          },
          readOnlyHint: true,
        ),
      ],
      templates: [McpResourceTemplate(uriTemplate: 'x://{y}', name: 'y')],
      prompts: [
        McpPrompt(
          name: 'p',
          arguments: [McpPromptArgument(name: 'z', isRequired: true)],
        ),
      ],
    );
    ok(await servers.saveCatalog('s1', catalog));
    expect(ok(await servers.readCatalog('s1')), catalog);
    ok(
      await servers.saveConnection(
        's1',
        status: ServerStatus.offline,
        at: day,
        detectedTransport: McpTransport.sse,
      ),
    );
    ok(await servers.setEnabled('s1', enabled: false));
    ok(await servers.saveConnection('s1', status: ServerStatus.error, at: day));
    expect(
      ok(await servers.find('s1')),
      server('s1').copyWith(
        status: ServerStatus.error,
        enabled: false,
        detectedTransport: () => McpTransport.sse,
      ),
    );
    ok(await servers.delete('s1'));
    expect(ok(await servers.readCatalog('s1')), isNull);
  });

  test('modifier un serveur garde ses règles et ses conversations', () async {
    ok(await servers.save(server('s1')));
    ok(await rules.save(rule('s1')));
    ok(
      await conversations.save(
        conversation('c1').copyWith(activeServerIds: {'s1'}),
      ),
    );
    ok(await servers.save(server('s1', name: 'Autre nom')));
    expect(ok(await rules.find('s1', 'create_note')), rule('s1'));
    expect(ok(await conversations.find('c1'))!.activeServerIds, {'s1'});
  });

  test('fournisseurs d’IA : la clé part avec le fournisseur', () async {
    final repository = DriftAiProviderRepository(db, secrets);
    final config = AiProviderConfig(
      type: AiProviderType.claude,
      defaultModel: 'm1',
      lastTestedAt: day,
    );
    ok(await repository.save(config));
    ok(await repository.save(config.copyWith(defaultModel: 'm2')));
    expect(await repository.watchAll().first, [
      config.copyWith(defaultModel: 'm2'),
    ]);
    secrets.values[SecretKey.aiKey('claude')] = const Secret('x');
    final catalog = ModelCatalog(const [
      LlmModel(id: 'm', name: 'M', contextWindow: 9, supportsTools: true),
      LlmModel(id: 'n'),
    ], day);
    ok(await repository.saveCatalog(AiProviderType.claude, catalog));
    ok(await repository.saveCatalog(AiProviderType.claude, catalog));
    expect(ok(await repository.readCatalog(AiProviderType.claude)), catalog);
    ok(await repository.delete(AiProviderType.claude));
    expect(ok(await repository.readCatalog(AiProviderType.claude)), isNull);
    expect(await repository.watchAll().first, isEmpty);
    expect(secrets.values, isEmpty);
  });

  test('conversations : ordre, recherche, suppression en cascade', () async {
    ok(await conversations.save(conversation('a', title: 'Courses 100%')));
    ok(
      await conversations.save(conversation('b', title: 'Voyage', minutes: 1)),
    );
    ok(
      await conversations.save(
        conversation('c', title: 'Vieux').copyWith(pinned: true, draft: 'x'),
      ),
    );
    Future<List<String>> ids([String search = '']) async => [
      for (final c in await conversations.watchAll(search: search).first)
        c.conversation.id,
    ];
    expect(await ids(), ['c', 'b', 'a']);
    expect(await ids('voy'), ['b']);
    expect(await ids('0%'), ['a']);
    expect(await ids('%'), ['a']);
    ok(
      await messages.save(
        Message(
          id: 'm',
          conversationId: 'a',
          role: MessageRole.user,
          createdAt: day,
        ),
      ),
    );
    ok(await conversations.delete('a'));
    expect(ok(await messages.readConversation('a')), isEmpty);
    expect(await db.select(db.messages).get(), isEmpty);
  });

  test('revenir au modèle par défaut efface bien l’ancien choix', () async {
    final chosen = conversation('a')
        .copyWith(provider: () => AiProviderType.claude, model: () => 'm1');
    ok(await conversations.save(chosen));
    expect(ok(await conversations.find('a')), chosen);
    final reset = chosen.copyWith(provider: () => null, model: () => null);
    ok(await conversations.save(reset));
    expect(ok(await conversations.find('a')), reset);
  });

  test('messages : contenu complet relu à l’identique, dans l’ordre', () async {
    ok(await conversations.save(conversation('c1')));
    Message message(String id) => Message(
      id: id,
      conversationId: 'c1',
      role: MessageRole.assistant,
      createdAt: day,
      text: 'Voilà 👋',
      status: MessageStatus.interrupted,
      toolCalls: const [
        ToolCall(
          id: 't1',
          serverId: 's1',
          toolName: 'plan',
          arguments: {
            'a': [
              1,
              2.5,
              null,
              {'b': true},
            ],
          },
          state: ToolCallState.failed,
          result: ToolResult('non', isError: true),
        ),
        ToolCall(id: 't2', serverId: 's1', toolName: 'x', arguments: {}),
      ],
      native: const NativeContent('claude', [
        {'type': 'thinking', 'signature': 's=='},
      ]),
    );
    // Même date : l'ordre d'enregistrement décide, même après une mise à jour.
    for (final id in ['z', 'a', 'z']) {
      ok(await messages.save(message(id)));
    }
    expect(ok(await messages.readConversation('c1')), [
      message('z'),
      message('a'),
    ]);
    ok(await messages.delete('z'));
    expect(await messages.watchConversation('c1').first, [message('a')]);
  });

  test('message sans conversation, contenu inconnu : échecs typés', () async {
    final orphan = Message(
      id: 'm',
      conversationId: 'absente',
      role: MessageRole.user,
      createdAt: day,
    );
    expect(
      (await messages.save(orphan) as Err<void>).failure,
      isA<DatabaseFailure>(),
    );
    ok(await conversations.save(conversation('absente')));
    ok(await messages.save(orphan));
    await db.customStatement("UPDATE messages SET content = '{\"v\":99}'");
    expect(
      await messages.readConversation('absente'),
      isA<Err<List<Message>>>(),
    );
    await expectLater(
      messages.watchConversation('absente').first,
      throwsA(isA<DatabaseFailure>()),
    );
  });

  test('une seule règle par outil', () async {
    ok(await servers.save(server('s1')));
    ok(await rules.save(rule('s1')));
    ok(await rules.save(rule('s1', ToolDecision.alwaysAllow)));
    expect(await rules.watchAll().first, [
      rule('s1', ToolDecision.alwaysAllow),
    ]);
    ok(await rules.delete('s1', 'create_note'));
    expect(ok(await rules.find('s1', 'create_note')), isNull);
  });

  test('journal : récent d’abord, limité, secrets masqués', () async {
    for (var i = 0; i < 3; i++) {
      ok(await log.save(entry('l$i', minutes: i)));
    }
    final recent = await log.watch(limit: 2).first;
    expect(recent.map((e) => e.id), ['l2', 'l1']);
    expect(recent.first.duration, const Duration(milliseconds: 42));
    expect(recent.first.arguments['title'], 'Pain');
    final raw = await db.customSelect('SELECT * FROM action_log').get();
    expect('${raw.map((r) => r.data)}', isNot(contains('S3cr3t')));
    ok(await log.clear());
    expect(await log.watch().first, isEmpty);
  });

  test('recherche : accents, passage du message, limite', () async {
    ok(await conversations.save(conversation('a', title: 'Déjeuner')));
    ok(await conversations.save(conversation('b', minutes: 1)));
    ok(
      await messages.save(
        Message(
          id: 'm',
          conversationId: 'b',
          role: MessageRole.user,
          createdAt: day,
          text: '${'long texte ' * 40}Réserver à Orléans ${'fin ' * 40}',
        ),
      ),
    );
    Future<List<ConversationSummary>> found(String search) =>
        conversations.watchAll(search: search).first;
    expect((await found('dejeu')).single.conversation.id, 'a');
    final hit = (await found('ORLEANS')).single;
    expect(hit.conversation.id, 'b');
    expect(hit.excerpt, contains('Orléans'));
    expect(hit.excerpt.length, lessThan(400));
    expect(await conversations.watchAll(limit: 1).first, hasLength(1));
  });

  test('5 000 messages : les derniers s’ouvrent vite, dans l’ordre', () async {
    ok(await conversations.save(conversation('c')));
    ok(
      await messages.saveAll([
        for (var i = 0; i < 5000; i++)
          Message(
            id: 'm$i',
            conversationId: 'c',
            role: i.isEven ? MessageRole.user : MessageRole.assistant,
            createdAt: day.add(Duration(seconds: i)),
            text: 'message $i ${'mot ' * 50}',
          ),
      ]),
    );
    final watch = Stopwatch()..start();
    final last = await messages.watchConversation('c', limit: 60).first;
    expect(watch.elapsed, lessThan(const Duration(milliseconds: 500)));
    expect(last, hasLength(60));
    expect((last.first.id, last.last.id), ('m4940', 'm4999'));
    ok(await conversations.delete('c'));
    expect(await db.select(db.messages).get(), isEmpty);
  });

  test('conversation vierge retirée, les autres gardées', () async {
    ok(await conversations.save(conversation('a')));
    ok(await conversations.save(conversation('b').copyWith(draft: 'x')));
    ok(await conversations.deleteIfBlank('a'));
    ok(await conversations.deleteIfBlank('b'));
    expect(ok(await conversations.find('a')), isNull);
    expect(ok(await conversations.find('b')), isNotNull);
    ok(await conversations.update('b', (c) => c.copyWith(title: 'T')));
    ok(await conversations.update('absente', (c) => c.copyWith(title: 'T')));
    expect(ok(await conversations.find('b'))!.draft, 'x');
    expect(await conversations.watch('b').first, isNotNull);
    expect(await conversations.watch('absente').first, isNull);
  });

  test('app tuée : appel « issue inconnue », accord jamais donné', () async {
    ok(await conversations.save(conversation('c')));
    ToolCall call(String id, ToolCallState state) => ToolCall(
      id: id,
      serverId: 's',
      toolName: 't',
      arguments: const {},
      state: state,
    );
    Message message(String id, MessageStatus status, List<ToolCall> calls) =>
        Message(
          id: id,
          conversationId: 'c',
          role: MessageRole.assistant,
          createdAt: day,
          text: 'début',
          status: status,
          toolCalls: calls,
        );
    ok(await messages.save(message('m1', MessageStatus.streaming, const [])));
    ok(
      await messages.save(
        message('m2', MessageStatus.complete, [
          call('fait', ToolCallState.done),
          call('parti', ToolCallState.running),
          call('attend', ToolCallState.awaitingConfirmation),
        ]),
      ),
    );
    ok(await log.save(entry('l').copyWith(state: ToolCallState.running)));
    ok(await messages.recover());
    ok(await log.recover());
    final [m1, m2] = ok(await messages.readConversation('c'));
    expect(m1.status, MessageStatus.interrupted);
    expect(m1.text, 'début');
    expect(m2.toolCalls.map((c) => c.state), [
      ToolCallState.done,
      ToolCallState.unknown,
      ToolCallState.cancelled,
    ]);
    expect((await log.watch().first).single.state, ToolCallState.unknown);
  });

  test('journal : filtres, purge, contenu très long coupé', () async {
    for (var i = 0; i < 4; i++) {
      ok(
        await log.save(
          entry('l$i', minutes: i).copyWith(
            state: i.isEven ? ToolCallState.failed : null,
            result: 'x' * 100000,
          ),
        ),
      );
    }
    Future<List<String>> ids(ActionLogFilter filter) async => [
      for (final e in await log.watch(filter: filter).first) e.id,
    ];
    expect(await ids(const ActionLogFilter(states: {ToolCallState.failed})), [
      'l2',
      'l0',
    ]);
    expect(await ids(const ActionLogFilter(tool: 'CREATE')), hasLength(4));
    expect(await ids(const ActionLogFilter(serverId: 'autre')), isEmpty);
    expect(
      await ids(ActionLogFilter(since: day.add(const Duration(minutes: 2)))),
      ['l3', 'l2'],
    );
    expect((await log.watch().first).first.result!.length, lessThan(30000));
    ok(await log.deleteBefore(day.add(const Duration(minutes: 1))));
    expect(await ids(const ActionLogFilter()), ['l3', 'l2', 'l1']);
  });

  test('durée de conservation du journal', () async {
    final settings = DriftSettingsRepository(db);
    expect(ok(await settings.readLogRetentionDays()), isNull);
    ok(await settings.writeLogRetentionDays(30));
    expect(ok(await settings.readLogRetentionDays()), 30);
    ok(await settings.writeLogRetentionDays(null));
    expect(ok(await settings.readLogRetentionDays()), isNull);
  });

  test('langue : enregistrée, modifiée, effacée', () async {
    final settings = DriftSettingsRepository(db);
    expect(ok(await settings.readLanguage()), isNull);
    ok(await settings.writeLanguage('fr'));
    ok(await settings.writeLanguage('en'));
    expect(ok(await settings.readLanguage()), 'en');
    ok(await settings.writeLanguage(null));
    expect(ok(await settings.readLanguage()), isNull);
  });

  test('revue du schéma : aucune colonne prévue pour un secret', () {
    final columns = [
      for (final table in db.allTables)
        for (final column in table.$columns)
          '${table.actualTableName}.${column.name}',
    ];
    expect(columns, isNotEmpty);
    // `secret_header_names` ne contient que des noms, pas de valeurs.
    expect(columns.where(Redactor.isSensitiveName), [
      'servers.secret_header_names',
    ]);
  });

  group('migrations', () {
    late Directory folder;
    late File file;
    setUp(() {
      folder = Directory.systemTemp.createTempSync('hubwren');
      file = File('${folder.path}/base.sqlite');
    });
    tearDown(() => folder.deleteSync(recursive: true));

    Future<void> fill() async {
      final v1 = AppDatabase(NativeDatabase(file));
      ok(await DriftServerRepository(v1, secrets).save(server('s1')));
      await v1.close();
    }

    test('le code correspond au schéma exporté de sa version', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      await verifier.migrateAndValidate(db, db.schemaVersion);
      final exported = File(
        'drift_schemas/drift_schema_v${db.schemaVersion}.json',
      );
      expect(
        jsonDecode(exported.readAsStringSync()),
        isA<Map<Object?, Object?>>(),
      );
    });

    test('v1 → v2 : schéma exact, serveur gardé', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(1);
      schema.rawDatabase.execute(
        'INSERT INTO servers (id, name, url, is_gateway, headers, '
        'secret_header_names, enabled, status) VALUES '
        "('s', 'Notes', 'https://a.example/mcp', 0, '{}', '[]', 1, 'unknown')",
      );
      final upgraded = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(upgraded, 4);
      final repository = DriftServerRepository(upgraded, secrets);
      expect(ok(await repository.find('s'))!.name, 'Notes');
      expect(ok(await repository.readCatalog('s')), isNull);
      await upgraded.close();
    });

    test('v2 → v3 : schéma exact, fournisseur gardé', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(2);
      schema.rawDatabase.execute(
        "INSERT INTO ai_providers (type, default_model) VALUES ('claude', 'm')",
      );
      final upgraded = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(upgraded, 4);
      final repository = DriftAiProviderRepository(upgraded, secrets);
      expect(
        ok(await repository.find(AiProviderType.claude))!.defaultModel,
        'm',
      );
      expect(ok(await repository.readCatalog(AiProviderType.claude)), isNull);
      await upgraded.close();
    });

    test('v3 → v4 : messages gardés, cherchables, coupures visibles', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(3);
      schema.rawDatabase
        ..execute(
          'INSERT INTO conversations (id, title, pinned, draft, created_at, '
          "updated_at) VALUES ('c', 'Voyage', 0, '', 1, 1)",
        )
        ..execute(
          'INSERT INTO messages (id, conversation_id, role, content, status, '
          "created_at) VALUES ('m', 'c', 'user', "
          "'{\"v\":1,\"text\":\"The vert\",\"toolCalls\":[]}', 'complete', 1)",
        );
      final upgraded = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(upgraded, 4);
      final conversations = DriftConversationRepository(upgraded);
      for (final search in ['VOYAGE', 'the vert']) {
        expect(
          await conversations.watchAll(search: search).first,
          hasLength(1),
          reason: search,
        );
      }
      final history = ok(
        await DriftMessageRepository(upgraded).readConversation('c'),
      );
      expect(history.single.text, 'The vert');
      await upgraded.close();
    });

    test(
      'version suivante fictive : données gardées, colonne ajoutée',
      () async {
        await fill();
        final v2 = FutureDatabase(NativeDatabase(file));
        final row = await v2
            .customSelect('SELECT name, note FROM servers')
            .getSingle();
        expect(row.data, {'name': 's1', 'note': 'vide'});
        await v2.close();
      },
    );

    test('migration interrompue : base intacte', () async {
      await fill();
      final broken = FutureDatabase(NativeDatabase(file), fails: true);
      await expectLater(
        broken.customSelect('SELECT 1').get(),
        throwsStateError,
      );
      await broken.close();
      final v1 = AppDatabase(NativeDatabase(file));
      expect(
        ok(await DriftServerRepository(v1, secrets).find('s1')),
        server('s1'),
      );
      await v1.close();
    });

    test('base plus récente que l’app : refusée, non abîmée', () async {
      final v2 = FutureDatabase(NativeDatabase(file));
      await v2.customSelect('SELECT 1').get();
      await v2.close();
      final v1 = AppDatabase(NativeDatabase(file));
      expect(
        await DriftSettingsRepository(v1).readLanguage(),
        isA<Err<String?>>(),
      );
      await v1.close();
    });
  });
}
