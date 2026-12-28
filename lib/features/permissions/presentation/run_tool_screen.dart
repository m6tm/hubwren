import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/domain/cancel_token.dart';
import '../../../core/domain/visible_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';
import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/mcp_server.dart';
import '../../servers/presentation/server_sessions.dart';
import '../domain/action_log.dart';
import '../domain/schema_form.dart';
import '../domain/tool_approval.dart';
import '../domain/tool_executor.dart';
import 'approval_screen.dart';
import 'tool_state_text.dart';

/// Exécution d'un outil à la main. Passe par les mêmes règles et la même
/// confirmation que l'IA.
class RunToolScreen extends ConsumerStatefulWidget {
  const RunToolScreen(this.server, this.tool, {super.key});

  final McpServer server;
  final McpTool tool;

  @override
  ConsumerState<RunToolScreen> createState() => _RunToolScreenState();
}

class _RunToolScreenState extends ConsumerState<RunToolScreen> {
  late final SchemaField _schema = SchemaField.parse(widget.tool.inputSchema);
  late FieldInput _input = FieldInput(_schema);
  late bool _raw = _schema.kind != FieldKind.object;
  final _json = TextEditingController(text: '{}');
  String? _jsonError;

  CancelToken? _cancel;
  ToolApproval? _approval;
  bool _sent = false;
  ToolOutcome? _outcome;
  Map<String, Object?> _lastArguments = const {};

  @override
  void dispose() {
    // Un appel déjà parti continue, et sa fin sera dans le journal.
    if (!_sent) _cancel?.cancel();
    _json.dispose();
    super.dispose();
  }

  /// `null` si la saisie est à corriger.
  Map<String, Object?>? _arguments() {
    if (!_raw) {
      final value = _input.read();
      return _input.hasError ? null : value! as Map<String, Object?>;
    }
    final l10n = context.l10n;
    _jsonError = null;
    try {
      if (jsonDecode(_json.text) case final Map<String, Object?> value) {
        final required = widget.tool.inputSchema['required'];
        final missing = [
          if (required is List)
            for (final name in required)
              if (!value.containsKey(name)) name,
        ];
        if (missing.isEmpty) return value;
        _jsonError = l10n.runMissing(missing.join(', '));
        return null;
      }
    } on FormatException {
      // Même message.
    }
    _jsonError = l10n.runNotObject;
    return null;
  }

  void _toggleRaw() {
    if (!_raw) {
      final value = _input.read();
      _input.hasError
          ? showMessage(context, context.l10n.runFixFirst)
          : setState(() {
              _json.text = const JsonEncoder.withIndent('  ').convert(value);
              _raw = true;
            });
      return;
    }
    final value = _arguments();
    if (value == null) return setState(() {});
    final input = FieldInput(_schema, value);
    // Ne rien perdre en route : sinon, rester en JSON.
    if (!const DeepCollectionEquality().equals(input.read(), value)) {
      showMessage(context, context.l10n.runKeepsJson);
      return;
    }
    setState(() {
      _input = input;
      _raw = false;
    });
  }

  Future<void> _run() async {
    FocusScope.of(context).unfocus();
    final arguments = _arguments();
    setState(() {});
    if (arguments == null || _cancel != null) return;
    final cancel = CancelToken();
    setState(() {
      _cancel = cancel;
      _sent = false;
      _outcome = null;
      _lastArguments = arguments;
    });
    final outcome = await ref
        .read(toolExecutorProvider)
        .run(
          ToolRequest(
            serverId: widget.server.id,
            serverName: widget.server.name,
            toolName: widget.tool.name,
            arguments: arguments,
            origin: ActionOrigin.manual,
          ),
          cancel: cancel,
          onApproval: (approval) {
            if (!mounted) return approval.answer(ApprovalAnswer.cancelled);
            setState(() => _approval = approval);
            unawaited(
              approval.answered.then((_) {
                if (mounted) setState(() => _approval = null);
              }),
            );
            unawaited(showApproval(context, approval));
          },
          onRunning: () async {
            _sent = true;
            return const Ok(null);
          },
        );
    if (!mounted) return;
    setState(() {
      _cancel = null;
      _approval = null;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final session = ref.watch(serverSessionProvider(widget.server.id));
    final connected = session?.isConnected ?? false;
    final outcome = _outcome;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.runTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              visibleText(widget.tool.name),
              style: theme.textTheme.titleLarge,
            ),
            Text(widget.server.name),
            const SizedBox(height: 16),
            if (_raw) ...[
              if (_schema.kind != FieldKind.object)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l10n.runOnlyJson),
                ),
              TextField(
                controller: _json,
                minLines: 5,
                maxLines: 16,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: InputDecoration(
                  labelText: l10n.runJson,
                  errorText: _jsonError,
                  errorMaxLines: 4,
                  border: const OutlineInputBorder(),
                ),
              ),
            ] else if (_input.children.isEmpty)
              Text(l10n.toolNoParameters)
            else
              for (final child in _input.children.values)
                _Field(child, key: ObjectKey(child)),
            if (_schema.kind == FieldKind.object)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _toggleRaw,
                  icon: Icon(_raw ? Icons.list_alt : Icons.data_object),
                  label: Text(_raw ? l10n.runShowForm : l10n.runShowJson),
                ),
              ),
            const SizedBox(height: 8),
            if (!connected)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l10n.toolProblemOffline),
              ),
            if (_cancel case final cancel?) ...[
              if (_approval case final approval?)
                FilledButton(
                  onPressed: () => showApproval(context, approval),
                  child: Text(l10n.approvalReview),
                )
              else
                const LinearProgressIndicator(),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: cancel.cancel,
                child: Text(l10n.actionCancel),
              ),
            ] else
              FilledButton.icon(
                onPressed: connected ? _run : null,
                icon: const Icon(Icons.play_arrow),
                label: Text(outcome == null ? l10n.runAction : l10n.runAgain),
              ),
            if (outcome != null) ...[
              const SizedBox(height: 24),
              _Outcome(outcome, _lastArguments),
            ],
          ],
        ),
      ),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome(this.outcome, this.arguments);

  final ToolOutcome outcome;
  final Map<String, Object?> arguments;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = toolStateStyle(context, outcome.state);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(style.icon, color: style.color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [
                    style.label,
                    if (outcome.duration case final duration?)
                      durationText(l10n, duration),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ToolCallDetails(
            arguments: arguments,
            result: outcome.result?.text,
            problem: toolProblemText(l10n, outcome.state, outcome.problem),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatefulWidget {
  const _Field(this.input, {this.label, super.key});

  final FieldInput input;

  /// Nom à la place de celui du champ, pour un élément de liste.
  final String? label;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  FieldInput get _input => widget.input;
  SchemaField get _field => widget.input.field;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = visibleText(widget.label ?? _field.title ?? _field.name);
    final label = _field.isRequired && widget.label == null ? '$name *' : name;
    final help = _field.description == null
        ? null
        : visibleText(_field.description!);
    final error = _input.error == null ? null : _message(l10n, _input.error!);
    final decoration = InputDecoration(
      labelText: label,
      helperText: help,
      helperMaxLines: 6,
      errorText: error,
      errorMaxLines: 4,
      border: const OutlineInputBorder(),
    );

    Widget group(List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          if (help != null) Text(help, style: theme.textTheme.bodySmall),
          if (error != null)
            Text(error, style: TextStyle(color: theme.colorScheme.error)),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );

    switch (_field.kind) {
      case FieldKind.object:
        return group([
          for (final child in _input.children.values)
            _Field(child, key: ObjectKey(child)),
        ]);
      case FieldKind.list:
        return group([
          for (final (index, item) in _input.items.indexed)
            Row(
              key: ObjectKey(item),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Field(item, label: '${index + 1}')),
                IconButton(
                  tooltip: l10n.runRemoveItem(index + 1),
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => setState(() => _input.removeItem(item)),
                ),
              ],
            ),
          TextButton.icon(
            onPressed: () => setState(_input.addItem),
            icon: const Icon(Icons.add),
            label: Text(l10n.runAddItem),
          ),
        ]);
      case FieldKind.boolean || FieldKind.choice:
        final choices = _field.kind == FieldKind.boolean
            ? const <Object?>[true, false]
            : _field.choices;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DropdownButtonFormField<Object?>(
            initialValue: _input.choice,
            isExpanded: true,
            decoration: decoration,
            items: [
              DropdownMenuItem<Object?>(child: Text(l10n.runNoChoice)),
              for (final choice in choices)
                DropdownMenuItem(
                  value: choice,
                  child: Text(switch (choice) {
                    true => l10n.runYes,
                    false => l10n.runNo,
                    _ => '$choice',
                  }, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => _input.choice = value,
          ),
        );
      case FieldKind.text ||
          FieldKind.number ||
          FieldKind.integer ||
          FieldKind.json:
        final isText = _field.kind == FieldKind.text;
        final isJson = _field.kind == FieldKind.json;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: TextFormField(
            initialValue: _input.text,
            onChanged: (text) => _input.text = text,
            minLines: isJson ? 3 : 1,
            maxLines: isJson || isText ? 8 : 1,
            autocorrect: false,
            keyboardType: isText || isJson
                ? TextInputType.multiline
                : const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
            decoration: isJson
                ? decoration.copyWith(labelText: l10n.fieldAsJson(label))
                : decoration,
          ),
        );
    }
  }

  static String _message(AppLocalizations l10n, FieldError error) {
    final limit = '${error.limit}';
    return switch (error.problem) {
      FieldProblem.required => l10n.promptArgumentMissing,
      FieldProblem.notNumber => l10n.fieldNotNumber,
      FieldProblem.notInteger => l10n.fieldNotInteger,
      FieldProblem.tooSmall => l10n.fieldTooSmall(limit),
      FieldProblem.tooBig => l10n.fieldTooBig(limit),
      FieldProblem.tooShort => l10n.fieldTooShort(limit),
      FieldProblem.tooLong => l10n.fieldTooLong(limit),
      FieldProblem.tooFew => l10n.fieldTooFew(limit),
      FieldProblem.tooMany => l10n.fieldTooMany(limit),
      FieldProblem.pattern => l10n.fieldPattern,
      FieldProblem.format => l10n.fieldFormat,
      FieldProblem.json => l10n.fieldJson,
    };
  }
}
