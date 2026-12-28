import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/mcp_client.dart';
import '../domain/mcp_server.dart';
import '../domain/server_draft.dart';
import '../../../core/presentation/common.dart';
import 'connection_test_panel.dart';
import 'server_sessions.dart';

class ServerFormScreen extends ConsumerStatefulWidget {
  const ServerFormScreen({this.serverId, super.key});

  /// `null` pour un nouveau serveur.
  final String? serverId;

  @override
  ConsumerState<ServerFormScreen> createState() => _ServerFormScreenState();
}

class _ServerFormScreenState extends ConsumerState<ServerFormScreen> {
  final _name = TextEditingController();
  final _url = TextEditingController();
  final _clientId = TextEditingController();
  final _clientSecret = TextEditingController();
  final List<_HeaderFields> _headers = [];
  McpTransport? _transport;
  bool _isGateway = false;

  McpServer? _server;
  bool _loading = false;
  bool _saving = false;
  bool _edited = false;

  /// Les erreurs s'affichent après une première tentative, ou dès qu'un champ
  /// est rempli.
  bool _submitted = false;
  String _savedClientId = '';

  @override
  void initState() {
    super.initState();
    if (widget.serverId != null) {
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    final id = widget.serverId!;
    final found = await ref.read(serverRepositoryProvider).find(id);
    final clientId = await ref.read(serverAuthProvider).readClientId(id);
    if (!mounted) return;
    final server = found is Ok<McpServer?> ? found.value : null;
    setState(() {
      _loading = false;
      _server = server;
      if (server == null) return;
      final draft = ServerDraft.of(server);
      _name.text = draft.name;
      _url.text = draft.url;
      _transport = draft.transport;
      _isGateway = draft.isGateway;
      _headers.addAll(draft.headers.map(_HeaderFields.new));
      if (clientId case Ok(value: final saved?)) {
        _savedClientId = _clientId.text = saved;
      }
    });
  }

  @override
  void dispose() {
    for (final controller in [_name, _url, _clientId, _clientSecret]) {
      controller.dispose();
    }
    for (final header in _headers) {
      header.dispose();
    }
    super.dispose();
  }

  ServerDraft get _draft => ServerDraft(
    name: _name.text,
    url: _url.text,
    transport: _transport,
    isGateway: _isGateway,
    headers: [for (final header in _headers) header.draft],
  );

  void _changed() => setState(() => _edited = true);

  void _leave() => context.go(
    _server == null ? AppRoutes.servers : AppRoutes.server(_server!.id),
  );

  Future<void> _save() async {
    setState(() => _submitted = true);
    final draft = _draft;
    if (!draft.isValid) return;
    setState(() => _saving = true);
    final auth = ref.read(serverAuthProvider);
    final manager = ref.read(serverManagerProvider);
    final result = await draft.save(
      ref.read(serverRepositoryProvider),
      ref.read(secretStoreProvider),
      replacing: _server,
    );
    AppFailure? failure;
    McpServer? saved;
    switch (result) {
      case Err(failure: final error):
        failure = error;
      case Ok(:final value):
        saved = value;
        final clientId = _clientId.text.trim();
        final secret = _clientSecret.text.trim();
        if (clientId != _savedClientId || secret.isNotEmpty) {
          final result = await auth.saveClientId(
            value.id,
            clientId,
            clientSecret: secret.isEmpty ? null : secret,
          );
          if (result case Err(failure: final error)) failure = error;
        }
        // Une nouvelle valeur secrète ne se voit pas dans la fiche : la
        // connexion doit être relancée ici.
        if (_server != null) await manager.reconnect(value.id);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure != null) {
      if (saved != null) _server = saved;
      return showFailure(context, failure);
    }
    context.go(AppRoutes.server(saved!.id));
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final leave = await confirm(
      context,
      title: l10n.discardTitle,
      action: l10n.discardConfirm,
      cancel: l10n.discardKeep,
    );
    if (leave && mounted) _leave();
  }

  String? _text(DraftError? error) {
    final l10n = context.l10n;
    return switch (error) {
      null => null,
      DraftError.nameMissing => l10n.draftNameMissing,
      DraftError.urlInvalid => l10n.draftUrlInvalid,
      DraftError.urlInsecure => l10n.draftUrlInsecure,
      DraftError.urlHoldsSecret => l10n.draftUrlSecret,
      DraftError.headerNameInvalid => l10n.draftHeaderName,
      DraftError.headerNameReserved => l10n.draftHeaderReserved,
      DraftError.headerNameDuplicate => l10n.draftHeaderDuplicate,
      DraftError.headerValueMissing => l10n.draftHeaderValueMissing,
      DraftError.headerValueInvalid => l10n.draftHeaderValue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = widget.serverId == null ? l10n.serverAdd : l10n.serverEdit;
    if (_loading || (widget.serverId != null && _server == null)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _loading
            ? const SkeletonList()
            : CenteredMessage(message: l10n.serverGone),
      );
    }
    final draft = _draft;
    String? shown(DraftError? error, TextEditingController field) =>
        _submitted || field.text.isNotEmpty ? _text(error) : null;
    final duplicate = ref
        .watch(serverSessionsProvider)
        .value
        ?.map((session) => session.server)
        .where((s) => s.id != _server?.id && s.url == draft.parsedUrl)
        .firstOrNull;
    return PopScope(
      canPop: !_edited || _saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.actionSave),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  onChanged: (_) => _changed(),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.fieldName,
                    errorText: _submitted ? _text(draft.nameError) : null,
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _url,
                  onChanged: (_) => _changed(),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l10n.fieldUrl,
                    hintText: l10n.fieldUrlHint,
                    errorText: shown(draft.urlError, _url),
                    errorMaxLines: 3,
                    helperText: duplicate == null
                        ? null
                        : l10n.draftUrlDuplicate(duplicate.name),
                    helperMaxLines: 2,
                  ),
                ),
                if (widget.serverId == null)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l10n.urlHelpTitle),
                    childrenPadding: const EdgeInsets.only(bottom: 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(l10n.urlHelp),
                      TextButton.icon(
                        onPressed: () => openLink(
                          context,
                          'https://modelcontextprotocol.io',
                        ),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(l10n.urlHelpMore),
                      ),
                    ],
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.fieldGateway),
                  value: _isGateway,
                  onChanged: (value) {
                    _isGateway = value;
                    _changed();
                  },
                ),
                if (_isGateway) ...[
                  Text(
                    l10n.gatewayHelpTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(l10n.gatewayHelp),
                  const SizedBox(height: 16),
                ],
                const SizedBox(height: 8),
                DropdownButtonFormField<McpTransport?>(
                  initialValue: _transport,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.fieldTransport),
                  items: [
                    for (final (value, label) in [
                      (null, l10n.transportAuto),
                      (McpTransport.streamableHttp, l10n.transportHttp),
                      (McpTransport.sse, l10n.transportSse),
                    ])
                      DropdownMenuItem(value: value, child: Text(label)),
                  ],
                  onChanged: (value) {
                    _transport = value;
                    _changed();
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.headers,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(l10n.headersHelp),
                for (final (index, header) in _headers.indexed)
                  _HeaderEditor(
                    key: ObjectKey(header),
                    fields: header,
                    nameError: shown(draft.headerNameError(index), header.name),
                    valueError: shown(
                      draft.headerValueError(index),
                      header.value,
                    ),
                    onChanged: _changed,
                    onRemove: () {
                      _headers.removeAt(index);
                      _changed();
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => header.dispose(),
                      );
                    },
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () {
                      _headers.add(_HeaderFields(const HeaderDraft()));
                      _changed();
                    },
                    icon: const Icon(Icons.add),
                    label: Text(l10n.headerAdd),
                  ),
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(l10n.oauthAdvanced),
                  childrenPadding: const EdgeInsets.only(bottom: 16),
                  children: [
                    SelectableText(
                      l10n.oauthAdvancedHelp(
                        '${ref.watch(serverAuthProvider).redirectUri}',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _clientId,
                      onChanged: (_) => _changed(),
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.oauthClientId,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _clientSecret,
                      onChanged: (_) => _changed(),
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.oauthClientSecret,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ConnectionTestPanel(
                  draft: draft,
                  serverId: _server?.id,
                  onInvalid: () => setState(() => _submitted = true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderFields {
  _HeaderFields(HeaderDraft draft)
    : name = TextEditingController(text: draft.name),
      value = TextEditingController(text: draft.value),
      sensitive = draft.markedSensitive,
      _storedName = draft.stored ? draft.name : null;

  final TextEditingController name;
  final TextEditingController value;
  bool sensitive;
  bool visible = false;
  final String? _storedName;

  /// Renommé, l'en-tête n'a plus de valeur dans le coffre.
  bool get stored => _storedName == name.text;

  HeaderDraft get draft => HeaderDraft(
    name: name.text,
    value: value.text,
    markedSensitive: sensitive,
    stored: stored,
  );

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

class _HeaderEditor extends StatelessWidget {
  const _HeaderEditor({
    required this.fields,
    required this.nameError,
    required this.valueError,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final _HeaderFields fields;
  final String? nameError;
  final String? valueError;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sensitive = fields.draft.sensitive;
    // Imposé quand l'app reconnaît un secret, ou qu'il est déjà au coffre.
    final forced = (sensitive && !fields.sensitive) || fields.stored;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: fields.name,
                  onChanged: (_) => onChanged(),
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l10n.headerName,
                    errorText: nameError,
                    errorMaxLines: 2,
                  ),
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: l10n.headerRemove,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: fields.value,
            onChanged: (_) => onChanged(),
            autocorrect: false,
            enableSuggestions: false,
            obscureText: sensitive && !fields.visible,
            decoration: InputDecoration(
              labelText: l10n.headerValue,
              errorText: valueError,
              errorMaxLines: 2,
              helperText: fields.stored ? l10n.headerStored : null,
              suffixIcon: sensitive
                  ? IconButton(
                      tooltip: fields.visible
                          ? l10n.secretHide
                          : l10n.secretShow,
                      onPressed: () {
                        fields.visible = !fields.visible;
                        onChanged();
                      },
                      icon: Icon(
                        fields.visible
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                    )
                  : null,
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.headerSensitive),
            subtitle: Text(l10n.headerSensitiveHelp),
            value: sensitive,
            onChanged: forced
                ? null
                : (value) {
                    fields.sensitive = value;
                    onChanged();
                  },
          ),
        ],
      ),
    );
  }
}
