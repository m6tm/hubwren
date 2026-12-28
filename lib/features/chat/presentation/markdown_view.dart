import 'package:flutter/gestures.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/common.dart';

/// Rendu du Markdown écrit par l'IA. Rien d'actif : le HTML reste du texte, une
/// image n'est jamais chargée, un lien demande confirmation.
class MarkdownView extends StatelessWidget {
  const MarkdownView(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, block) in splitMarkdown(text).indexed)
        _Block(block, key: ValueKey(index)),
    ],
  );
}

/// Découpe aux lignes vides hors des blocs de code, des listes et des citations.
/// Pendant l'écriture, seul le dernier morceau change et se recalcule.
List<String> splitMarkdown(String text) {
  final blocks = <String>[];
  final current = <String>[];
  String? fence;
  var blank = false;
  void flush() {
    if (current.any((line) => line.trim().isNotEmpty)) {
      blocks.add(current.join('\n'));
    }
    current.clear();
  }

  for (final line in text.split('\n')) {
    final mark = RegExp(r'^\s*(`{3,}|~{3,})').firstMatch(line)?[1];
    if (fence == null) {
      final continues = RegExp(r'^(\s{2,}|\t|\s*([-*+>]|\d+[.)])(\s|$))');
      if (blank && !continues.hasMatch(line) && line.trim().isNotEmpty) flush();
      if (mark != null) fence = mark;
    } else if (mark != null &&
        mark[0] == fence[0] &&
        mark.length >= fence.length &&
        line.trim() == mark) {
      fence = null;
    }
    blank = fence == null && line.trim().isEmpty;
    current.add(line);
  }
  flush();
  return blocks;
}

class _Block extends StatefulWidget {
  const _Block(this.text, {super.key});

  final String text;

  @override
  State<_Block> createState() => _BlockState();
}

class _BlockState extends State<_Block> {
  late List<md.Node> _nodes = _parse();
  final List<TapGestureRecognizer> _links = [];

  List<md.Node> _parse() => md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parse(widget.text);

  @override
  void didUpdateWidget(_Block old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _nodes = _parse();
  }

  void _clearLinks() {
    for (final link in _links) {
      link.dispose();
    }
    _links.clear();
  }

  @override
  void dispose() {
    _clearLinks();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clearLinks();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _blocks(_nodes, Theme.of(context).textTheme.bodyLarge!),
    );
  }

  List<Widget> _blocks(List<md.Node> nodes, TextStyle style) {
    final widgets = <Widget>[];
    var inline = <md.Node>[];
    void flush() {
      if (inline.isEmpty) return;
      widgets.add(_paragraph(inline, style));
      inline = [];
    }

    for (final node in nodes) {
      if (node is md.Element && _isBlock(node.tag)) {
        flush();
        widgets.add(_block(node, style));
      } else {
        inline.add(node);
      }
    }
    flush();
    return widgets;
  }

  static bool _isBlock(String tag) => const {
    'p',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'ul',
    'ol',
    'blockquote',
    'pre',
    'table',
    'hr',
    'section',
  }.contains(tag);

  Widget _paragraph(List<md.Node> nodes, TextStyle style) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text.rich(TextSpan(children: _spans(nodes, style), style: style)),
  );

  Widget _block(md.Element element, TextStyle style) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final children = element.children ?? const <md.Node>[];
    switch (element.tag) {
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        final text = theme.textTheme;
        return Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _paragraph(children, switch (element.tag) {
              'h1' => text.headlineSmall!,
              'h2' => text.titleLarge!,
              _ => text.titleMedium!,
            }),
          ),
        );
      case 'ul' || 'ol':
        final start = int.tryParse(element.attributes['start'] ?? '') ?? 1;
        final items = children.whereType<md.Element>().toList();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, item) in items.indexed)
                _item(
                  item,
                  element.tag == 'ol' ? '${start + index}.' : '•',
                  style,
                ),
            ],
          ),
        );
      case 'blockquote':
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsetsDirectional.only(start: 12),
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: colors.outlineVariant, width: 3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _blocks(
              children,
              style.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        );
      case 'pre':
        return CodeBlock(element.textContent.trimRight());
      case 'table':
        return _table(element, style);
      case 'hr':
        return const Divider(height: 24);
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _blocks(children, style),
        );
    }
  }

  Widget _item(md.Element item, String marker, TextStyle style) {
    var children = item.children ?? const <md.Node>[];
    var bullet = marker;
    final first = children.firstOrNull;
    if (first is md.Element && first.tag == 'input') {
      bullet = first.attributes.containsKey('checked') ? '☑' : '☐';
      children = children.sublist(1);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 8, 0),
          child: Text(bullet, style: style),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _blocks(children, style),
          ),
        ),
      ],
    );
  }

  Widget _table(md.Element table, TextStyle style) {
    final rows = [
      for (final part in table.children!.whereType<md.Element>())
        ...part.children!.whereType<md.Element>(),
    ];
    final columns = rows.fold(0, (most, row) {
      final count = row.children!.length;
      return count > most ? count : most;
    });
    if (columns == 0) return const SizedBox();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
        children: [
          for (final row in rows)
            TableRow(
              children: [
                for (var i = 0; i < columns; i++)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: i >= row.children!.length
                          ? const SizedBox()
                          : _cell(row.children![i] as md.Element, style),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cell(md.Element cell, TextStyle style) {
    final cellStyle = cell.tag == 'th'
        ? style.copyWith(fontWeight: FontWeight.w600)
        : style;
    return Text.rich(
      TextSpan(children: _spans(cell.children ?? const [], cellStyle)),
      style: cellStyle,
    );
  }

  List<InlineSpan> _spans(List<md.Node> nodes, TextStyle style) => [
    for (final node in nodes) _span(node, style),
  ];

  InlineSpan _span(md.Node node, TextStyle style) {
    if (node is! md.Element) {
      return TextSpan(
        text: node.textContent.replaceAll(
          RegExp(r'<br\s*/?>', caseSensitive: false),
          '\n',
        ),
        style: style,
      );
    }
    final colors = Theme.of(context).colorScheme;
    final children = node.children ?? const <md.Node>[];
    TextSpan styled(TextStyle style) =>
        TextSpan(children: _spans(children, style));
    switch (node.tag) {
      case 'strong':
        return styled(style.copyWith(fontWeight: FontWeight.w700));
      case 'em':
        return styled(style.copyWith(fontStyle: FontStyle.italic));
      case 'del':
        return styled(style.copyWith(decoration: TextDecoration.lineThrough));
      case 'code':
        return TextSpan(
          text: node.textContent,
          style: style.copyWith(
            fontFamily: 'monospace',
            backgroundColor: colors.surfaceContainerHighest,
          ),
        );
      case 'br':
        return const TextSpan(text: '\n');
      case 'a':
        return _link(node.textContent, node.attributes['href'] ?? '', style);
      case 'img':
        final url = node.attributes['src'] ?? '';
        final alt = node.attributes['alt'] ?? '';
        return _link(
          context.l10n.markdownImage(alt.isEmpty ? url : alt),
          url,
          style,
        );
      default:
        return styled(style);
    }
  }

  InlineSpan _link(String label, String url, TextStyle style) {
    final tap = TapGestureRecognizer()..onTap = () => openLink(context, url);
    _links.add(tap);
    return TextSpan(
      text: label.isEmpty ? url : label,
      recognizer: tap,
      style: style.copyWith(
        color: Theme.of(context).colorScheme.primary,
        decoration: TextDecoration.underline,
      ),
    );
  }
}

/// Montre l'adresse complète avant d'ouvrir le navigateur : le texte d'un lien
/// peut mentir, et une adresse peut emporter des données.
Future<void> openLink(BuildContext context, String url) async {
  final l10n = context.l10n;
  final uri = Uri.tryParse(url);
  if (uri == null || !const {'https', 'http', 'mailto'}.contains(uri.scheme)) {
    showMessage(context, l10n.linkRefused);
    return;
  }
  final accepted = await confirm(
    context,
    title: l10n.linkTitle,
    body: uri.host.isEmpty ? '$uri' : '${uri.host}\n\n$uri',
    action: l10n.linkOpen,
  );
  if (!accepted) return;
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) showMessage(context, l10n.linkFailed);
}

class CodeBlock extends StatelessWidget {
  const CodeBlock(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            tooltip: context.l10n.actionCopy,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () => copyText(context, code),
          ),
          SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Text(
                code,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
