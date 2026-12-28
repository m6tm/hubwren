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
import '../domain/mcp_client.dart';
import '../domain/server_catalog.dart';
import '../domain/server_session.dart';
import '../../../core/presentation/common.dart';
import 'prompts_tab.dart';
import 'resources_tab.dart';
import 'server_sessions.dart';
import 'server_status.dart';
import 'servers_screen.dart';
import 'sign_in.dart';
import 'tools_tab.dart';

class ServerDetailScreen extends ConsumerWidget {
  const ServerDetailScreen({required this.serverId, super.key});

  final String serverId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(serverSessionProvider(serverId));
    if (session == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ref.watch(serverSessionsProvider).isLoading
            ? const SkeletonList()
            : CenteredMessage(message: l10n.serverGone),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(session.server.name),
          actions: [
            ServerMenu(
              session.server,
              onDeleted: () => context.go(AppRoutes.servers),
            ),
          ],
        ),
        body: Column(
          children: [
            _Header(session),
            TabBar(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              tabs: [
                Tab(text: l10n.tabTools),
                Tab(text: l10n.tabResources),
                Tab(text: l10n.tabPrompts),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  CatalogView(
                    session: session,
                    builder: (catalog) => ToolsTab(session.server, catalog),
                  ),
                  CatalogView(
                    session: session,
                    builder: (catalog) => ResourcesTab(serverId, catalog),
                  ),
                  CatalogView(
                    session: session,
                    builder: (catalog) => PromptsTab(serverId, catalog),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header(this.session);

  final ServerSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    final server = session.server;
    final info = session.info;
    final transport = server.transport ?? server.detectedTransport;
    final manager = ref.read(serverManagerProvider);
    return Glass(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${server.url}',
            style: small,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (info != null)
            Text(
              l10n.detailVersion(info.name, info.version, info.protocolVersion),
              style: small,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          Text(
            [
              switch (transport) {
                McpTransport.streamableHttp => l10n.transportHttp,
                McpTransport.sse => l10n.transportSse,
                null => l10n.transportAuto,
              },
              if (server.isGateway) l10n.serverViaGateway,
            ].join(' · '),
            style: small,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: ServerStatusLabel(session)),
              if (session.phase == SessionPhase.authRequired)
                FilledButton(
                  onPressed: () => signIn(context, ref, server),
                  child: Text(l10n.actionSignIn),
                )
              else if (session.phase == SessionPhase.offline ||
                  session.phase == SessionPhase.error)
                FilledButton.tonal(
                  onPressed: () => manager.reconnect(server.id),
                  child: Text(l10n.actionRetry),
                )
              else if (session.isConnected)
                _SignOutButton(server.id),
            ],
          ),
          if (session.failure case final failure?)
            Text(
              session.isConnected
                  ? l10n.catalogPartial
                  : describe(failure, l10n).message,
              style: small,
            ),
        ],
      ),
    );
  }
}

/// Visible seulement si une connexion OAuth est enregistrée.
class _SignOutButton extends ConsumerStatefulWidget {
  const _SignOutButton(this.serverId);

  final String serverId;

  @override
  ConsumerState<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends ConsumerState<_SignOutButton> {
  late final Future<Result<bool>> _signedIn = ref
      .read(serverAuthProvider)
      .isSignedIn(widget.serverId);

  Future<void> _signOut() async {
    final manager = ref.read(serverManagerProvider);
    final result = await ref.read(serverAuthProvider).signOut(widget.serverId);
    if (result case Err(:final failure) when mounted) {
      showFailure(context, failure);
    }
    await manager.reconnect(widget.serverId);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _signedIn,
    builder: (context, snapshot) => switch (snapshot.data) {
      Ok(value: true) => TextButton(
        onPressed: _signOut,
        child: Text(context.l10n.actionSignOut),
      ),
      _ => const SizedBox.shrink(),
    },
  );
}

/// États communs aux trois onglets : chargement, erreur, hors ligne, contenu.
class CatalogView extends ConsumerWidget {
  const CatalogView({required this.session, required this.builder, super.key});

  final ServerSession session;
  final Widget Function(ServerCatalog catalog) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final manager = ref.read(serverManagerProvider);
    final id = session.server.id;
    final catalog = session.catalog;
    if (catalog == null) {
      if (session.phase == SessionPhase.connecting) return const SkeletonList();
      final failure = session.failure;
      return CenteredMessage(
        scene: session.phase == SessionPhase.offline ? Scene.asleep : null,
        message: failure == null
            ? l10n.statusDisabled
            : describe(failure, l10n).message,
      );
    }
    final stale =
        !session.isConnected && session.phase != SessionPhase.connecting;
    return RefreshIndicator(
      onRefresh: () => manager.refresh(id),
      child: Column(
        children: [
          if (stale)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
              child: SizedBox(
                width: double.infinity,
                child: Text(l10n.catalogStale),
              ),
            ),
          Expanded(child: builder(catalog)),
        ],
      ),
    );
  }
}
