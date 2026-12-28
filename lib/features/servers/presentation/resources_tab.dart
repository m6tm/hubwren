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

class ResourcesTab extends StatelessWidget {
  const ResourcesTab(this.serverId, this.catalog, {super.key});

  final String serverId;
  final ServerCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final resources = catalog.resources ?? const <McpResource>[];
    final templates = catalog.templates;
    if (resources.isEmpty && templates.isEmpty) {
      return CenteredMessage(message: l10n.resourcesEmpty);
    }
    Widget tile(
      String name,
      String uri,
      String? mimeType,
      String? description, {
      VoidCallback? onTap,
    }) => ListTile(
      title: Text(name),
      subtitle: Text(
        [uri, ?mimeType, ?description].join('\n'),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        tooltip: l10n.resourceCopyUri,
        icon: const Icon(Icons.copy),
        onPressed: () => copyText(context, uri),
      ),
      onTap: onTap,
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: listPadding(context, top: 12),
      children: [
        if (resources.isNotEmpty)
          GlassGroup(
            children: [
              for (final resource in resources)
                tile(
                  resource.name,
                  resource.uri,
                  resource.mimeType,
                  resource.description,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ResourceScreen(serverId, resource),
                    ),
                  ),
                ),
            ],
          ),
        if (templates.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              l10n.resourceTemplates,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 8),
          GlassGroup(
            children: [
              for (final template in templates)
                tile(
                  template.name,
                  template.uriTemplate,
                  template.mimeType,
                  template.description,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

String formatSize(int bytes) => switch (bytes) {
  < 1024 => '$bytes o',
  < 1024 * 1024 => '${(bytes / 1024).round()} Kio',
  _ => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mio',
};

class ResourceScreen extends ConsumerStatefulWidget {
  const ResourceScreen(this.serverId, this.resource, {super.key});

  final String serverId;
  final McpResource resource;

  @override
  ConsumerState<ResourceScreen> createState() => _ResourceScreenState();
}

class _ResourceScreenState extends ConsumerState<ResourceScreen> {
  /// Au-delà, le texte est coupé.
  static const _maxCharacters = 200000;

  /// Le texte est affiché par morceaux : seuls ceux à l'écran sont mis en page.
  static const _chunk = 2000;

  late Future<Result<List<McpResourceContent>>> _content = _read();

  Future<Result<List<McpResourceContent>>> _read() async =>
      await ref
          .read(serverManagerProvider)
          .client(widget.serverId)
          ?.readResource(widget.resource.uri) ??
      const Err(McpNotConnected());

  List<Widget Function(BuildContext)> _rows(List<McpResourceContent> contents) {
    final l10n = context.l10n;
    final rows = <Widget Function(BuildContext)>[];
    for (final content in contents) {
      final text = content.text;
      if (text == null) {
        rows.add(
          (_) => Text(l10n.resourceBinary(formatSize(content.binarySize))),
        );
        continue;
      }
      if (text.length > _maxCharacters) {
        rows.add((_) => Text(l10n.resourceTruncated(formatSize(text.length))));
      }
      final end = text.length.clamp(0, _maxCharacters);
      for (var start = 0; start < end;) {
        var stop = (start + _chunk).clamp(0, end);
        // Couper à une fin de ligne quand il y en a une.
        final line = stop < end ? text.lastIndexOf('\n', stop) : -1;
        if (line > start) stop = line + 1;
        final part = text.substring(start, stop);
        rows.add((_) => SelectableText(part));
        start = stop;
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.resource.name),
        actions: [
          IconButton(
            tooltip: l10n.resourceCopyUri,
            icon: const Icon(Icons.copy),
            onPressed: () => copyText(context, widget.resource.uri),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: _content,
          builder: (context, snapshot) {
            switch (snapshot.data) {
              case null:
                return const SkeletonList();
              case Err(:final failure):
                return CenteredMessage(
                  message: describe(failure, l10n).message,
                  actionLabel: l10n.actionRetry,
                  onAction: () => setState(() => _content = _read()),
                );
              case Ok(:final value):
                final rows = _rows(value);
                if (rows.isEmpty) {
                  return CenteredMessage(message: l10n.resourceNoContent);
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: rows.length,
                  itemBuilder: (context, index) => rows[index](context),
                );
            }
          },
        ),
      ),
    );
  }
}
