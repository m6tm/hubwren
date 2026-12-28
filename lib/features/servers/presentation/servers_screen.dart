import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/router.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/art.dart';
import '../../../core/presentation/glass.dart';
import '../domain/mcp_server.dart';
import '../domain/server_session.dart';
import '../../../core/presentation/common.dart';
import 'server_sessions.dart';
import 'server_status.dart';
import 'sign_in.dart';

class ServersScreen extends ConsumerWidget {
  const ServersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sessions = ref.watch(serverSessionsProvider);
    return Scaffold(
      appBar: bigAppBar(context, l10n.tabServers),
      floatingActionButton: sessions.value?.isEmpty ?? true
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.go(AppRoutes.newServer),
              icon: const Icon(Icons.add),
              label: Text(l10n.serverAdd),
            ),
      body: switch (sessions) {
        AsyncValue(:final error?) => CenteredMessage(
          message: describe(
            error is AppFailure ? error : const UnknownFailure(),
            l10n,
          ).message,
          actionLabel: l10n.actionRetry,
          onAction: () => ref.invalidate(serverManagerProvider),
        ),
        AsyncValue(value: null) => const SkeletonList(),
        AsyncValue(value: []) => CenteredMessage(
          scene: Scene.empty,
          title: l10n.serversEmpty,
          message: l10n.serversEmptyHint,
          actionLabel: l10n.serverAdd,
          onAction: () => context.go(AppRoutes.newServer),
        ),
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: ref.read(serverManagerProvider).refreshAll,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            // Le dernier serveur doit pouvoir passer au-dessus du bouton.
            padding: listPadding(context, bottom: 88),
            itemCount: value.length,
            itemBuilder: (_, index) => _ServerTile(
              value[index],
              key: ValueKey(value[index].server.id),
            ),
          ),
        ),
      },
    );
  }
}

class _ServerTile extends ConsumerWidget {
  const _ServerTile(this.session, {super.key});

  final ServerSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final server = session.server;
    final details = [
      server.url.host,
      if (session.catalog case final catalog?)
        l10n.serverToolCount(catalog.tools.length),
      if (server.isGateway) l10n.serverViaGateway,
    ].join(' · ');
    final problem = switch (session.phase) {
      SessionPhase.error || SessionPhase.offline => session.failure,
      _ => null,
    };
    return Glass(
      radius: 22,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      onTap: () => context.go(AppRoutes.server(server.id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 4, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    server.name,
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    details,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ServerStatusLabel(session),
                  if (problem != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        describe(problem, l10n).message,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  if (session.phase == SessionPhase.authRequired)
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: () => signIn(context, ref, server),
                      child: Text(l10n.actionSignIn),
                    ),
                ],
              ),
            ),
            Semantics(
              label: l10n.serverEnable(server.name),
              child: Switch(
                value: server.enabled,
                onChanged: (enabled) => _setEnabled(context, ref, enabled),
              ),
            ),
            ServerMenu(server),
          ],
        ),
      ),
    );
  }

  Future<void> _setEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final result = await ref
        .read(serverRepositoryProvider)
        .setEnabled(session.server.id, enabled: enabled);
    if (result case Err(:final failure) when context.mounted) {
      showFailure(context, failure);
    }
  }
}

enum _Action { refresh, edit, delete }

class ServerMenu extends ConsumerWidget {
  const ServerMenu(this.server, {this.onDeleted, super.key});

  final McpServer server;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return PopupMenuButton<_Action>(
      tooltip: l10n.serverMenu(server.name),
      onSelected: (action) async {
        switch (action) {
          case _Action.refresh:
            await ref.read(serverManagerProvider).refresh(server.id);
          case _Action.edit:
            context.go(AppRoutes.editServer(server.id));
          case _Action.delete:
            await _delete(context, ref);
        }
      },
      itemBuilder: (_) => [
        if (server.enabled)
          PopupMenuItem(
            value: _Action.refresh,
            child: Text(l10n.actionRefresh),
          ),
        PopupMenuItem(value: _Action.edit, child: Text(l10n.actionEdit)),
        PopupMenuItem(value: _Action.delete, child: Text(l10n.actionDelete)),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final accepted = await confirm(
      context,
      title: l10n.serverDeleteTitle(server.name),
      body: l10n.serverDeleteBody,
      action: l10n.actionDelete,
    );
    if (!accepted || !context.mounted) return;
    final auth = ref.read(serverAuthProvider);
    final servers = ref.read(serverRepositoryProvider);
    // Révoque la connexion chez le service avant d'oublier les jetons. Un
    // échec n'empêche pas la suppression, qui vide le coffre elle-même.
    await auth.signOut(server.id);
    final result = await servers.delete(server.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        onDeleted?.call();
      case Err(:final failure):
        showFailure(context, failure);
    }
  }
}
