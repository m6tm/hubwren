import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/glass.dart';
import '../../permissions/domain/tool_rule.dart';
import '../../permissions/presentation/permission_state.dart';
import '../../permissions/presentation/run_tool_screen.dart';
import '../domain/mcp_client.dart';
import '../domain/mcp_server.dart';
import '../domain/server_catalog.dart';
import '../../../core/presentation/common.dart';
import 'server_sessions.dart';

class ToolsTab extends ConsumerStatefulWidget {
  const ToolsTab(this.server, this.catalog, {super.key});

  final McpServer server;
  final ServerCatalog catalog;

  @override
  ConsumerState<ToolsTab> createState() => _ToolsTabState();
}

class _ToolsTabState extends ConsumerState<ToolsTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = widget.catalog.tools;
    if (all.isEmpty) return CenteredMessage(message: l10n.toolsEmpty);
    final decisions =
        ref.watch(toolDecisionsProvider(widget.server.id)).value ?? const {};
    final query = _search.text.trim().toLowerCase();
    final tools = [
      for (final tool in all)
        if ([
          tool.name,
          tool.title,
          tool.description,
        ].any((text) => text != null && text.toLowerCase().contains(query)))
          tool,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            autocorrect: false,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.toolSearch,
            ),
          ),
        ),
        Expanded(
          child: tools.isEmpty
              ? CenteredMessage(message: l10n.toolsNoMatch)
              : ListView.builder(
                  padding: listPadding(context, top: 12),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: tools.length,
                  itemBuilder: (context, index) {
                    final tool = tools[index];
                    final decision = decisions[tool.name] ?? ToolDecision.ask;
                    return Glass(
                      radius: 20,
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ToolScreen(widget.server, tool),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tool.title ?? tool.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (tool.description case final description?)
                              Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            const SizedBox(height: 8),
                            _Badges(tool, decision),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Badges extends StatelessWidget {
  const _Badges(this.tool, this.decision);

  final McpTool tool;
  final ToolDecision decision;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    Widget badge(IconData icon, String text, {bool strong = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: strong ? colors.tertiary : colors.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: strong ? colors.tertiary : colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        if (tool.mayModify)
          badge(Icons.edit_outlined, l10n.toolModifies, strong: true)
        else
          badge(Icons.visibility_outlined, l10n.toolReadOnly),
        switch (decision) {
          ToolDecision.ask => badge(Icons.help_outline, l10n.ruleAsk),
          ToolDecision.alwaysAllow => badge(
            Icons.done_all,
            l10n.ruleAllow,
            strong: true,
          ),
          ToolDecision.block => badge(Icons.block, l10n.ruleBlock),
        },
      ],
    );
  }
}

/// Description complète d'un outil. Les textes viennent du serveur : ils sont
/// affichés tels quels, sans mise en forme.
class ToolScreen extends ConsumerWidget {
  const ToolScreen(this.server, this.tool, {super.key});

  final McpServer server;
  final McpTool tool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decision =
        ref.watch(toolDecisionsProvider(server.id)).value?[tool.name] ??
        ToolDecision.ask;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final parameters = _parameters(tool.inputSchema);
    return Scaffold(
      appBar: AppBar(title: Text(tool.title ?? tool.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (tool.title != null)
              SelectableText(tool.name, style: theme.textTheme.bodySmall),
            _Badges(tool, decision),
            Text(l10n.toolHintNotice, style: theme.textTheme.bodySmall),
            if (tool.description case final description?) ...[
              const SizedBox(height: 16),
              SelectableText(description),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RunToolScreen(server, tool),
                ),
              ),
              icon: const Icon(Icons.play_arrow),
              label: Text(l10n.runAction),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text(l10n.ruleTitle)),
                DecisionMenu(
                  toolName: tool.name,
                  current: decision,
                  onChanged: (decision) => changeDecision(
                    context,
                    ref,
                    server: server,
                    tool: tool,
                    decision: decision,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.toolParameters, style: theme.textTheme.titleMedium),
            if (parameters.isEmpty) Text(l10n.toolNoParameters),
            for (final parameter in parameters)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(parameter.name, style: theme.textTheme.titleSmall),
                    Text(
                      [
                        parameter.type,
                        if (parameter.isRequired) l10n.parameterRequired,
                      ].where((text) => text.isNotEmpty).join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                    if (parameter.description case final description?)
                      Text(description),
                    if (parameter.choices case final choices?)
                      Text(l10n.parameterChoices(choices)),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.toolSchema),
              children: [
                SelectableText(
                  const JsonEncoder.withIndent('  ').convert(tool.inputSchema),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Lecture prudente : un schéma peut contenir n'importe quoi.
  static List<
    ({
      String name,
      String type,
      bool isRequired,
      String? description,
      String? choices,
    })
  >
  _parameters(Map<String, Object?> schema) {
    final properties = schema['properties'];
    if (properties is! Map) return const [];
    final required = schema['required'];
    return [
      for (final MapEntry(:key, :value) in properties.entries)
        (
          name: '$key',
          type: value is Map ? _type(value) : '',
          isRequired: required is List && required.contains(key),
          description: value is Map && value['description'] is String
              ? value['description'] as String
              : null,
          choices: value is Map && value['enum'] is List
              ? (value['enum'] as List).join(', ')
              : null,
        ),
    ];
  }

  static String _type(Map<Object?, Object?> schema) {
    final type = switch (schema['type']) {
      final String type => type,
      final List<Object?> types => types.join(' | '),
      _ => '',
    };
    final items = schema['items'];
    return type == 'array' && items is Map ? 'array<${_type(items)}>' : type;
  }
}
