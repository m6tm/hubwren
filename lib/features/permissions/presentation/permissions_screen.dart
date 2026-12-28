import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/domain/fold_text.dart';
import '../../../core/domain/visible_text.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/glass.dart';
import '../../../core/presentation/common.dart';
import '../../chat/domain/message.dart';
import '../../servers/domain/mcp_client.dart';
import '../../servers/domain/server_session.dart';
import '../../servers/presentation/server_sessions.dart';
import '../domain/action_log.dart';
import '../domain/tool_policy.dart';
import '../domain/tool_rule.dart';
import 'permission_state.dart';
import 'tool_state_text.dart';

enum _LogAction { retention, clear }

class PermissionsScreen extends ConsumerWidget {
  const PermissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.permissionsTitle),
          actions: [
            PopupMenuButton<_LogAction>(
              tooltip: l10n.logMenu,
              onSelected: (action) => switch (action) {
                _LogAction.retention => _retention(context, ref),
                _LogAction.clear => _clear(context, ref),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _LogAction.retention,
                  child: Text(l10n.logRetention),
                ),
                PopupMenuItem(
                  value: _LogAction.clear,
                  child: Text(l10n.logClear),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            tabs: [
              Tab(text: l10n.permissionsAllowed),
              Tab(text: l10n.permissionsBlocked),
              Tab(text: l10n.permissionsLog),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _Rules(ToolDecision.alwaysAllow),
            _Rules(ToolDecision.block),
            _Log(),
          ],
        ),
      ),
    );
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final accepted = await confirm(
      context,
      title: l10n.logClearTitle,
      body: l10n.logClearBody,
      action: l10n.logClearConfirm,
    );
    if (!accepted) return;
    final result = await ref.read(actionLogRepositoryProvider).clear();
    if (result case Err(:final failure) when context.mounted) {
      showFailure(context, failure);
    }
  }

  Future<void> _retention(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final settings = ref.read(settingsRepositoryProvider);
    final log = ref.read(actionLogRepositoryProvider);
    final read = await settings.readLogRetentionDays();
    if (!context.mounted) return;
    if (read case Err(:final failure)) return showFailure(context, failure);
    // Zéro : toujours garder.
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.logRetention),
        children: [
          RadioGroup<int>(
            groupValue: (read as Ok<int?>).value ?? 0,
            onChanged: (days) => Navigator.pop(context, days),
            child: Column(
              children: [
                for (final days in const [0, 30, 90, 365])
                  RadioListTile<int>(
                    value: days,
                    title: Text(
                      days == 0 ? l10n.logKeepAlways : l10n.logKeepDays(days),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked == null) return;
    var result = await settings.writeLogRetentionDays(
      picked == 0 ? null : picked,
    );
    if (result is Ok && picked > 0) {
      result = await log.deleteBefore(
        DateTime.now().subtract(Duration(days: picked)),
      );
    }
    if (result case Err(:final failure) when context.mounted) {
      showFailure(context, failure);
    }
  }
}

Widget _error(BuildContext context, Object error, VoidCallback retry) =>
    CenteredMessage(
      message: describe(
        error is AppFailure ? error : const UnknownFailure(),
        context.l10n,
      ).message,
      actionLabel: context.l10n.actionRetry,
      onAction: retry,
    );

class _Rules extends ConsumerStatefulWidget {
  const _Rules(this.decision);

  final ToolDecision decision;

  @override
  ConsumerState<_Rules> createState() => _RulesState();
}

class _RulesState extends ConsumerState<_Rules> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = ref.watch(toolRulesProvider);
    if (result.error case final error?) {
      return _error(context, error, () => ref.invalidate(toolRulesProvider));
    }
    final all = result.value;
    if (all == null) return const SkeletonList();
    final rules = [
      for (final rule in all)
        if (rule.decision == widget.decision) rule,
    ];
    if (rules.isEmpty) {
      return CenteredMessage(
        message: widget.decision == ToolDecision.block
            ? l10n.permissionsNoBlocked
            : l10n.permissionsNoAllowed,
      );
    }
    final sessions = {
      for (final session
          in ref.watch(serverSessionsProvider).value ?? const <ServerSession>[])
        session.server.id: session,
    };
    final query = foldText(_query.trim());
    final groups = <String, List<ToolRule>>{};
    for (final rule in rules) {
      if (foldText(rule.toolName).contains(query)) {
        (groups[rule.serverId] ??= []).add(rule);
      }
    }
    return ListView(
      padding: listPadding(context, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            onChanged: (text) => setState(() => _query = text),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.toolSearch,
            ),
          ),
        ),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.toolsNoMatch, textAlign: TextAlign.center),
          ),
        for (final MapEntry(key: serverId, value: group) in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  sessions[serverId]?.server.name ?? l10n.serverGone,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: () => _removeAll(
                    sessions[serverId]?.server.name ?? '',
                    rules.where((rule) => rule.serverId == serverId).toList(),
                  ),
                  child: Text(l10n.rulesRemoveAll),
                ),
              ],
            ),
          ),
          GlassGroup(
            children: [
              for (final rule in group)
                _tile(
                  rule,
                  sessions[serverId]?.catalog?.tools
                      .where((tool) => tool.name == rule.toolName)
                      .firstOrNull,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _tile(ToolRule rule, McpTool? tool) {
    final l10n = context.l10n;
    final server = ref.watch(serverSessionProvider(rule.serverId))?.server;
    final changed =
        rule.decision == ToolDecision.alwaysAllow &&
        (rule.invalidated ||
            (tool != null &&
                server != null &&
                rule.toolFingerprint != ToolPolicy.fingerprint(server, tool)));
    return ListTile(
      title: Text(visibleText(rule.toolName)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.ruleSince(_date(context).format(rule.createdAt.toLocal()))),
          if (changed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.published_with_changes,
                  size: 16,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 4),
                Expanded(child: Text(l10n.ruleInvalidated)),
              ],
            ),
          // Sous le nom : à côté, il ne tient pas avec de grands caractères.
          DecisionMenu(
            toolName: rule.toolName,
            current: rule.decision,
            canAllow: tool != null && server != null,
            onChanged: (decision) async {
              if (tool != null && server != null) {
                return changeDecision(
                  context,
                  ref,
                  server: server,
                  tool: tool,
                  decision: decision,
                );
              }
              // Outil inconnu pour le moment : bloquer et redemander restent
              // possibles.
              final rules = ref.read(toolRuleRepositoryProvider);
              final result = await (decision == ToolDecision.block
                  ? rules.save(
                      ToolRule(
                        serverId: rule.serverId,
                        toolName: rule.toolName,
                        decision: decision,
                        createdAt: DateTime.now().toUtc(),
                      ),
                    )
                  : rules.delete(rule.serverId, rule.toolName));
              if (result case Err(:final failure) when mounted) {
                showFailure(context, failure);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _removeAll(String server, List<ToolRule> rules) async {
    final l10n = context.l10n;
    final accepted = await confirm(
      context,
      title: l10n.rulesRemoveTitle(server),
      body: l10n.rulesRemoveBody(rules.length),
      action: l10n.rulesRemoveAll,
    );
    if (!accepted) return;
    for (final rule in rules) {
      final result = await ref
          .read(toolRuleRepositoryProvider)
          .delete(rule.serverId, rule.toolName);
      if (result case Err(:final failure)) {
        if (mounted) showFailure(context, failure);
        return;
      }
    }
  }
}

DateFormat _date(BuildContext context) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_Hm();

class _Log extends ConsumerStatefulWidget {
  const _Log();

  @override
  ConsumerState<_Log> createState() => _LogState();
}

class _LogState extends ConsumerState<_Log> with AutomaticKeepAliveClientMixin {
  static const _page = 50;

  final _tool = TextEditingController();
  Timer? _typing;
  ActionLogFilter _filter = const ActionLogFilter();
  int _days = 0;
  int _limit = _page;
  List<ActionLogEntry>? _shown;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _typing?.cancel();
    _tool.dispose();
    super.dispose();
  }

  void _set({
    String? tool,
    String? Function()? serverId,
    Set<ToolCallState>? states,
    int? days,
  }) => setState(() {
    _limit = _page;
    _days = days ?? _days;
    _filter = ActionLogFilter(
      tool: tool ?? _filter.tool,
      serverId: serverId == null ? _filter.serverId : serverId(),
      states: states ?? _filter.states,
      since: days == null
          ? _filter.since
          : days == 0
          ? null
          : DateTime.now().subtract(Duration(days: days)),
    );
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final query = (filter: _filter, limit: _limit);
    final result = ref.watch(actionLogProvider(query));
    if (result.error case final error?) {
      return _error(
        context,
        error,
        () => ref.invalidate(actionLogProvider(query)),
      );
    }
    final entries = _shown = result.value ?? _shown;
    if (entries == null) return const SkeletonList();
    if (entries.isEmpty && _filter.isEmpty) {
      return CenteredMessage(message: l10n.logEmpty);
    }
    final servers = {
      for (final session
          in ref.watch(serverSessionsProvider).value ?? const <ServerSession>[])
        session.server.id: session.server.name,
      for (final entry in entries)
        if (entry.serverId.isNotEmpty) entry.serverId: entry.serverName,
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _tool,
            onChanged: (text) {
              _typing?.cancel();
              _typing = Timer(
                const Duration(milliseconds: 250),
                () => _set(tool: text.trim()),
              );
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.toolSearch,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              _chip<String>(
                label: servers[_filter.serverId] ?? l10n.logServer,
                selected: _filter.serverId != null,
                values: {'': l10n.logAll, ...servers},
                onSelected: (id) =>
                    _set(serverId: () => id.isEmpty ? null : id),
              ),
              _chip<ToolCallState?>(
                label: _filter.states.isEmpty
                    ? l10n.logState
                    : toolStateStyle(context, _filter.states.single).label,
                selected: _filter.states.isNotEmpty,
                values: {
                  null: l10n.logAll,
                  for (final state in const [
                    ToolCallState.done,
                    ToolCallState.failed,
                    ToolCallState.refused,
                    ToolCallState.blocked,
                    ToolCallState.cancelled,
                    ToolCallState.unknown,
                  ])
                    state: toolStateStyle(context, state).label,
                },
                onSelected: (state) => _set(states: {?state}),
              ),
              _chip<int>(
                label: _days == 0 ? l10n.logPeriod : l10n.logLastDays(_days),
                selected: _days != 0,
                values: {
                  0: l10n.logAll,
                  for (final days in const [1, 7, 30])
                    days: l10n.logLastDays(days),
                },
                onSelected: (days) => _set(days: days),
              ),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? CenteredMessage(message: l10n.logNoMatch)
              : NotificationListener<ScrollEndNotification>(
                  onNotification: (scroll) {
                    if (scroll.metrics.extentAfter < 400 &&
                        entries.length == _limit) {
                      setState(() => _limit += _page);
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: listPadding(context, top: 8),
                    itemCount: entries.length,
                    itemBuilder: (_, index) => _EntryTile(entries[index]),
                  ),
                ),
        ),
      ],
    );
  }

  /// Un menu ne rend pas une valeur nulle : la clé est enveloppée.
  Widget _chip<T>({
    required String label,
    required bool selected,
    required Map<T, String> values,
    required ValueChanged<T> onSelected,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: PopupMenuButton<(T,)>(
      onSelected: (value) => onSelected(value.$1),
      itemBuilder: (_) => [
        for (final MapEntry(:key, :value) in values.entries)
          PopupMenuItem(value: (key,), child: Text(value)),
      ],
      child: Chip(
        label: Text(label),
        avatar: Icon(selected ? Icons.check : Icons.filter_list, size: 18),
      ),
    ),
  );
}

class _EntryTile extends StatelessWidget {
  const _EntryTile(this.entry);

  final ActionLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final style = toolStateStyle(context, entry.state);
    return Glass(
      radius: 20,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ListTile(
        leading: Icon(style.icon, color: style.color),
        title: Text(visibleText(entry.toolName)),
        subtitle: Text(
          [
            if (entry.serverName.isNotEmpty) entry.serverName,
            style.label,
            _date(context).format(entry.startedAt.toLocal()),
          ].join(' · '),
        ),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => LogEntryScreen(entry))),
      ),
    );
  }
}

class LogEntryScreen extends StatelessWidget {
  const LogEntryScreen(this.entry, {super.key});

  final ActionLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = toolStateStyle(context, entry.state);
    final conversationId = entry.conversationId;
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('$label : $value'),
    );
    return Scaffold(
      appBar: AppBar(title: Text(visibleText(entry.toolName))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Icon(style.icon, color: style.color),
                const SizedBox(width: 8),
                Expanded(child: Text(style.label)),
              ],
            ),
            const SizedBox(height: 8),
            if (entry.serverName.isNotEmpty)
              line(l10n.logServer, entry.serverName),
            line(
              l10n.logDate,
              _date(context).format(entry.startedAt.toLocal()),
            ),
            if (entry.duration case final duration?)
              line(l10n.logDuration, durationText(l10n, duration)),
            line(
              l10n.logOrigin,
              entry.origin == ActionOrigin.manual
                  ? l10n.logOriginManual
                  : l10n.logOriginModel,
            ),
            if (entry.approval case final approval?)
              line(
                l10n.logApproval,
                approval == ActionApproval.rule
                    ? l10n.logApprovalRule
                    : l10n.logApprovalOnce,
              ),
            if (conversationId != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () =>
                      context.go(AppRoutes.conversation(conversationId)),
                  child: Text(l10n.logOpenConversation),
                ),
              ),
            const SizedBox(height: 8),
            ToolCallDetails(
              arguments: entry.arguments,
              result: entry.result,
              problem: toolProblemText(l10n, entry.state, entry.problem),
            ),
            const SizedBox(height: 16),
            Text(l10n.logMasked, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
