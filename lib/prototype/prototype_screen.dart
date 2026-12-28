import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../core/domain/secret.dart';
import '../core/domain/secret_store.dart';
import '../core/errors/result.dart';
import '../core/l10n/l10n.dart';
import '../core/network/app_http_client.dart';
import '../core/network/logging_http_client.dart';
import '../features/ai_providers/data/claude_provider.dart';
import '../features/servers/data/mcp_dart_client.dart';
import '../features/servers/data/oauth/loopback_authorizer.dart';
import '../features/servers/data/oauth/mcp_oauth.dart';
import '../features/servers/domain/mcp_client.dart';
import 'prototype_loop.dart';

const _pretty = JsonEncoder.withIndent('  ');

/// PROTOTYPE de la Phase 0, à jeter. Rien n'est écrit sur le téléphone.
class PrototypeScreen extends StatefulWidget {
  const PrototypeScreen({super.key});

  @override
  State<PrototypeScreen> createState() => _PrototypeScreenState();
}

class _PrototypeScreenState extends State<PrototypeScreen> {
  final _url = TextEditingController();
  final _headerName = TextEditingController();
  final _headerValue = TextEditingController();
  final _apiKey = TextEditingController();
  final _message = TextEditingController();

  late final _authorizer = LoopbackAuthorizer(
    doneMessage: () => context.l10n.protoAuthDone,
  );
  late final _oauth = McpOAuth(
    secrets: _MemorySecretStore(),
    authorizer: _authorizer,
    httpClient: _httpClient,
  );
  late final McpClient _mcp = McpDartClient(
    httpClient: (url) => OAuthHttpClient(
      inner: _httpClient(responseTimeout: null),
      auth: _oauth,
      serverId: _serverId,
      serverUrl: url,
    ),
  );
  static const _serverId = 'prototype';

  bool _legacySse = false;
  bool _busy = false;
  String? _connection;
  McpServerInfo? _server;
  List<McpTool> _tools = const [];
  final List<String> _networkLog = [];
  final List<(String, bool)> _trace = [];
  PrototypeLoop? _loop;
  http.Client? _llmClient;

  @override
  void dispose() {
    _llmClient?.close();
    unawaited(_mcp.close());
    unawaited(_authorizer.close());
    for (final controller in [
      _url,
      _headerName,
      _headerValue,
      _apiKey,
      _message,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  http.Client _httpClient({
    Duration? responseTimeout = const Duration(seconds: 90),
  }) => AppHttpClient(
    responseTimeout: responseTimeout,
    inner: LoggingHttpClient(_log, inner: http.Client(), withHeaderNames: true),
  );

  void _log(String line) {
    if (mounted) setState(() => _networkLog.add(line));
  }

  Future<void> _connect() async {
    final url = Uri.tryParse(_url.text.trim());
    if (url == null) return;
    setState(() {
      _busy = true;
      _server = null;
      _connection = null;
      _tools = const [];
      _loop = null;
    });
    final trusted = <String>{};
    while (true) {
      final watch = Stopwatch()..start();
      final endpoint = McpEndpoint(
        url: url,
        transport: _legacySse ? McpTransport.sse : McpTransport.streamableHttp,
        headers: {
          if (_headerName.text.trim() case final name when name.isNotEmpty)
            name: _headerValue.text.trim(),
        },
      );
      var result = await _mcp.connect(endpoint);
      if (result case Err(failure: AuthRequired())) {
        result = switch (await _oauth.signIn(
          _serverId,
          url,
          trustedHosts: trusted,
        )) {
          Ok() => await _mcp.connect(endpoint),
          Err(:final failure) => Err(failure),
        };
      }
      final elapsed = watch.elapsedMilliseconds;
      if (!mounted) return;
      final l10n = context.l10n;
      switch (result) {
        case Err(failure: OAuthHostUntrusted(:final host)):
          final accepted = await _ask(
            title: l10n.protoTrustTitle(host),
            body: l10n.protoTrustBody(url.host, host),
          );
          if (accepted && trusted.add(host)) continue;
          _connection = l10n.protoFailure(host);
        case Err(:final failure):
          _connection = l10n.protoFailure('$failure');
        case Ok(:final value):
          _server = value;
          _connection = l10n.protoConnected(
            value.name,
            value.version,
            value.protocolVersion,
            elapsed,
          );
          switch (await _mcp.listTools()) {
            case Ok(value: final tools):
              _tools = tools;
            case Err(:final failure):
              _connection = l10n.protoFailure('$failure');
          }
      }
      if (mounted) setState(() => _busy = false);
      return;
    }
  }

  Future<bool> _ask({required String title, required String body}) async {
    if (!mounted) return false;
    final answer = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.protoRefuse),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.protoAllow),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _send() async {
    final text = _message.text.trim();
    final key = _apiKey.text.trim();
    if (text.isEmpty || key.isEmpty) return;
    _message.clear();
    final client = _llmClient = _httpClient();
    // La clé peut avoir changé : le fournisseur est relu à chaque envoi.
    final loop = _loop ??= PrototypeLoop(
      provider: () => ClaudeProvider(
        readKey: () async => Ok(Secret(_apiKey.text.trim())),
        client: _llmClient!,
      ),
      mcp: _mcp,
      tools: _tools,
      confirm: (tool, arguments) => _ask(
        title: context.l10n.protoConfirmTitle(tool.name),
        body: _pretty.convert(arguments),
      ),
      trace: _onTrace,
    );
    setState(() => _busy = true);
    await loop.send(text);
    client.close();
    _llmClient = null;
    if (mounted) setState(() => _busy = false);
  }

  bool _streaming = false;

  void _onTrace(TraceEvent event) {
    if (!mounted) return;
    final l10n = context.l10n;
    void add(String line, {bool error = false}) => _trace.add((line, error));
    setState(() {
      if (event is TraceText) {
        if (event.firstAfter case final delay?) {
          add(l10n.protoFirstToken(delay.inMilliseconds));
        }
        if (_streaming) {
          final (previous, _) = _trace.removeLast();
          add('$previous${event.text}');
        } else {
          add(event.text);
        }
        _streaming = true;
        return;
      }
      _streaming = false;
      switch (event) {
        case TraceText():
          break;
        case TraceUser(:final text):
          add(l10n.protoYou(text));
        case TraceReplyEnd(:final done):
          add(
            l10n.protoUsage(
              done.inputTokens,
              done.outputTokens,
              done.stop.name,
            ),
          );
        case TraceToolCall(:final name, :final arguments):
          add(l10n.protoToolCall(name, arguments));
        case TraceToolResult(:final name, :final content, isError: false):
          add(l10n.protoToolResult(name, content));
        case TraceToolResult(:final name, :final content):
          add(l10n.protoToolError(name, content), error: true);
        case TraceFailure(:final failure):
          add(l10n.protoFailure('$failure'), error: true);
        case TraceLimit(:final iterations):
          add(l10n.protoLimit(iterations), error: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titles = Theme.of(context).textTheme.titleMedium;
    final error = TextStyle(color: Theme.of(context).colorScheme.error);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.protoTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.protoServer, style: titles),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(labelText: l10n.protoUrl),
            ),
            TextField(
              controller: _headerName,
              autocorrect: false,
              decoration: InputDecoration(labelText: l10n.protoHeaderName),
            ),
            TextField(
              controller: _headerValue,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.protoHeaderValue),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.protoLegacySse),
              value: _legacySse,
              onChanged: (value) => setState(() => _legacySse = value),
            ),
            FilledButton(
              onPressed: _busy ? null : _connect,
              child: Text(l10n.protoConnect),
            ),
            if (_connection case final text?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SelectableText(
                  text,
                  style: _server == null ? error : null,
                ),
              ),
            if (_server case final server?) ...[
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l10n.protoCapabilities),
                children: [
                  SelectableText(_pretty.convert(server.capabilities)),
                ],
              ),
              Text(l10n.protoTools(_tools.length), style: titles),
              for (final tool in _tools)
                _ToolTile(key: ValueKey(tool.name), tool: tool, mcp: _mcp),
            ],
            const Divider(height: 32),
            Text(l10n.protoConversation, style: titles),
            TextField(
              controller: _apiKey,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(labelText: l10n.protoApiKey),
            ),
            TextField(
              controller: _message,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: l10n.protoMessage),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _llmClient != null
                  ? () => _llmClient?.close()
                  : _busy
                  ? null
                  : _send,
              child: Text(_llmClient != null ? l10n.protoStop : l10n.protoSend),
            ),
            for (final (line, isError) in _trace)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SelectableText(line, style: isError ? error : null),
              ),
            const Divider(height: 32),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.protoNetworkLog),
              children: [SelectableText(_networkLog.join('\n'))],
            ),
          ],
        ),
      ),
    );
  }
}

/// Les jetons du prototype disparaissent avec lui.
class _MemorySecretStore implements SecretStore {
  final Map<SecretKey, Secret> _values = {};

  @override
  Future<Result<Secret?>> read(SecretKey key) async => Ok(_values[key]);

  @override
  Future<Result<void>> write(SecretKey key, Secret value) async {
    _values[key] = value;
    return const Ok(null);
  }

  @override
  Future<Result<void>> delete(SecretKey key) async {
    _values.remove(key);
    return const Ok(null);
  }

  @override
  Future<Result<void>> deleteServer(String serverId) => clear();

  @override
  Future<Result<bool>> contains(SecretKey key) async =>
      Ok(_values.containsKey(key));

  @override
  Future<Result<void>> clear() async {
    _values.clear();
    return const Ok(null);
  }
}

class _ToolTile extends StatefulWidget {
  const _ToolTile({required this.tool, required this.mcp, super.key});

  final McpTool tool;
  final McpClient mcp;

  @override
  State<_ToolTile> createState() => _ToolTileState();
}

class _ToolTileState extends State<_ToolTile> {
  final _arguments = TextEditingController(text: '{}');
  String? _response;
  bool _calling = false;

  @override
  void dispose() {
    _arguments.dispose();
    super.dispose();
  }

  Future<void> _call() async {
    final l10n = context.l10n;
    Object? arguments;
    try {
      arguments = jsonDecode(_arguments.text);
    } on FormatException {
      // Traité avec les autres valeurs qui ne sont pas des objets.
    }
    if (arguments is! Map<String, Object?>) {
      setState(() => _response = l10n.protoInvalidJson);
      return;
    }
    setState(() => _calling = true);
    final result = await widget.mcp.callTool(widget.tool.name, arguments);
    if (!mounted) return;
    setState(() {
      _calling = false;
      _response = switch (result) {
        Ok(:final value) => _pretty.convert(value.raw),
        Err(:final failure) => l10n.protoFailure('$failure'),
      };
    });
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(widget.tool.name),
    subtitle: Text(
      widget.tool.description ?? '',
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    ),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SelectableText(_pretty.convert(widget.tool.inputSchema)),
      TextField(
        controller: _arguments,
        maxLines: null,
        autocorrect: false,
        decoration: InputDecoration(labelText: context.l10n.protoArguments),
      ),
      TextButton(
        onPressed: _calling ? null : _call,
        child: Text(context.l10n.protoCall),
      ),
      if (_response case final response?) SelectableText(response),
    ],
  );
}
