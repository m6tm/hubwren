import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/glass.dart';
import '../domain/mcp_client.dart';
import '../domain/server_catalog.dart';
import '../../../core/presentation/common.dart';

class PromptsTab extends StatelessWidget {
  const PromptsTab(this.serverId, this.catalog, {super.key});

  final String serverId;
  final ServerCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prompts = catalog.prompts ?? const <McpPrompt>[];
    if (prompts.isEmpty) return CenteredMessage(message: l10n.promptsEmpty);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: listPadding(context, top: 12),
      children: [
        GlassGroup(
          children: [
            for (final prompt in prompts)
              ListTile(
                title: Text(prompt.title ?? prompt.name),
                subtitle: Text(
                  [
                    ?prompt.description,
                    if (prompt.arguments.isNotEmpty)
                      [
                        for (final argument in prompt.arguments)
                          argument.isRequired
                              ? '${argument.name} (${l10n.parameterRequired})'
                              : argument.name,
                      ].join(', '),
                  ].join('\n'),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PromptScreen(serverId, prompt),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class PromptScreen extends ConsumerStatefulWidget {
  const PromptScreen(this.serverId, this.prompt, {super.key});

  final String serverId;
  final McpPrompt prompt;

  @override
  ConsumerState<PromptScreen> createState() => _PromptScreenState();
}

class _PromptScreenState extends ConsumerState<PromptScreen> {
  late final _fields = {
    for (final argument in widget.prompt.arguments)
      argument.name: TextEditingController(),
  };
  bool _submitted = false;
  bool _running = false;
  Result<List<McpPromptMessage>>? _result;

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  bool _isMissing(McpPromptArgument argument) =>
      argument.isRequired && _fields[argument.name]!.text.trim().isEmpty;

  Future<void> _run() async {
    setState(() => _submitted = true);
    if (widget.prompt.arguments.any(_isMissing)) return;
    setState(() => _running = true);
    final result =
        await ref
            .read(serverManagerProvider)
            .client(widget.serverId)
            ?.getPrompt(
              widget.prompt.name,
              arguments: {
                for (final MapEntry(:key, :value) in _fields.entries)
                  if (value.text.isNotEmpty) key: value.text,
              },
            ) ??
        const Err<List<McpPromptMessage>>(McpNotConnected());
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final prompt = widget.prompt;
    return Scaffold(
      appBar: AppBar(title: Text(prompt.title ?? prompt.name)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (prompt.description case final description?)
                SelectableText(description),
              for (final argument in prompt.arguments) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _fields[argument.name],
                  onChanged: (_) => setState(() {}),
                  minLines: 1,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: argument.isRequired
                        ? '${argument.name} (${l10n.parameterRequired})'
                        : argument.name,
                    helperText: argument.description,
                    helperMaxLines: 3,
                    errorText: _submitted && _isMissing(argument)
                        ? l10n.promptArgumentMissing
                        : null,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _running ? null : _run,
                child: Text(l10n.promptRun),
              ),
              const SizedBox(height: 16),
              if (_result case Err(:final failure))
                Text(
                  describe(failure, l10n).message,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (_result case Ok(:final value))
                for (final message in value) ...[
                  Text(
                    message.fromUser
                        ? l10n.promptFromUser
                        : l10n.promptFromAssistant,
                    style: theme.textTheme.titleSmall,
                  ),
                  SelectableText(message.text ?? l10n.promptNotText),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
