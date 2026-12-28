import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/domain/secret_store.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/features/servers/domain/mcp_client.dart';
import 'package:hubwren/features/servers/domain/mcp_server.dart';
import 'package:hubwren/features/servers/domain/server_draft.dart';

import '../support/fakes.dart';

void main() {
  T ok<T>(Result<T> result) => (result as Ok<T>).value;
  ServerDraft draft({
    String url = 'https://a.example/mcp',
    List<HeaderDraft> headers = const [],
  }) => ServerDraft(name: 'A', url: url, headers: headers);

  test('adresses', () {
    for (final (url, error) in [
      ('', DraftError.urlInvalid),
      ('a.example/mcp', DraftError.urlInvalid),
      ('ftp://a.example', DraftError.urlInvalid),
      ('http://a.example/mcp', DraftError.urlInsecure),
      ('https://a.example/mcp?api_key=x', DraftError.urlHoldsSecret),
      ('https://moi:mdp@a.example/', DraftError.urlHoldsSecret),
      ('http://192.168.1.10:3000/mcp', null),
      (' https://a.example/mcp ', null),
    ]) {
      expect(draft(url: url).urlError, error, reason: url);
    }
  });

  test('en-têtes : nom, doublon, valeur', () {
    final d = draft(
      headers: const [
        HeaderDraft(name: 'X Perso', value: 'a'),
        HeaderDraft(name: 'Mcp-Session-Id', value: 'a'),
        HeaderDraft(name: 'X-A', value: 'a'),
        HeaderDraft(name: 'x-a', value: 'é'),
        HeaderDraft(name: 'X-B'),
        HeaderDraft(name: 'X-C', stored: true),
      ],
    );
    expect(
      [for (var i = 0; i < 6; i++) d.headerNameError(i)],
      [
        DraftError.headerNameInvalid,
        DraftError.headerNameReserved,
        null,
        DraftError.headerNameDuplicate,
        null,
        null,
      ],
    );
    expect(d.headerValueError(3), DraftError.headerValueInvalid);
    expect(d.headerValueError(4), DraftError.headerValueMissing);
    expect(d.headerValueError(5), isNull);
    expect(d.isValid, false);
  });

  test(
    'secrets au coffre, jamais dans la fiche ; gardés à l’édition',
    () async {
      final servers = FakeServerRepository();
      final secrets = FakeSecretStore();
      final created = ok(
        await draft(
          headers: const [
            HeaderDraft(name: 'Authorization', value: 'Bearer abc'),
            HeaderDraft(name: 'X-Perso', value: 'privé', markedSensitive: true),
            HeaderDraft(name: 'X-Lang', value: 'fr'),
          ],
        ).save(servers, secrets),
      );
      expect(created.headers, {'X-Lang': 'fr'});
      expect(created.secretHeaders, {'Authorization', 'X-Perso'});
      final key = SecretKey.header(created.id, 'authorization');
      expect(secrets.values[key]!.reveal(), 'Bearer abc');

      final edited = ServerDraft(
        name: 'B',
        url: 'https://b.example/mcp',
        headers: ServerDraft.of(created).headers
            .where((h) => h.name != 'X-Perso')
            .toList(),
      );
      final saved = ok(await edited.save(servers, secrets, replacing: created));
      expect((saved.id, saved.name), (created.id, 'B'));
      expect(secrets.values.keys, [key]);
      final endpoint = ok(
        await ServerDraft.of(saved).toEndpoint(secrets, serverId: saved.id),
      );
      expect(endpoint.headers, {'X-Lang': 'fr', 'Authorization': 'Bearer abc'});
    },
  );

  test('base en panne : aucun secret orphelin', () async {
    final servers = FakeServerRepository()..failure = const DatabaseFailure();
    final secrets = FakeSecretStore();
    final result = await draft(
      headers: const [HeaderDraft(name: 'X-Api-Key', value: 'a')],
    ).save(servers, secrets);
    expect(result, isA<Err<McpServer>>());
    expect(secrets.values, isEmpty);
  });

  test('changer d’adresse relance la détection du transport', () async {
    final servers = FakeServerRepository();
    final secrets = FakeSecretStore();
    final server = McpServer(
      id: 's',
      name: 'A',
      url: Uri.parse('https://a.example/mcp'),
      detectedTransport: McpTransport.sse,
    );
    final same = await draft().save(servers, secrets, replacing: server);
    expect(ok(same).detectedTransport, McpTransport.sse);
    final moved = await draft(url: 'https://b.example/')
        .save(servers, secrets, replacing: server);
    expect(ok(moved).detectedTransport, isNull);
  });
}
