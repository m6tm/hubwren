import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/ai_providers/domain/ai_provider_config.dart';
import '../features/ai_providers/presentation/ai_provider_screen.dart';
import '../features/ai_providers/presentation/ai_providers_screen.dart';
import '../features/chat/presentation/conversations_screen.dart';
import '../features/servers/presentation/server_detail_screen.dart';
import '../features/servers/presentation/server_form_screen.dart';
import '../features/servers/presentation/servers_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../prototype/prototype_screen.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const chat = '/chat';
  static const servers = '/servers';
  static const settings = '/settings';
  static const newServer = '/servers/new';
  static String server(String id) => '/servers/$id';
  static String editServer(String id) => '/servers/$id/edit';
  static const aiProviders = '/settings/ai';
  static String aiProvider(AiProviderType type) => '/settings/ai/${type.name}';
  static const prototype = '/prototype';
}

/// Ouvre l'écran jetable de la Phase 0 à la place de l'app :
/// `flutter run --dart-define=HUBWREN_PROTOTYPE=true`.
const prototypeEnabled = bool.fromEnvironment('HUBWREN_PROTOTYPE');

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: prototypeEnabled ? AppRoutes.prototype : AppRoutes.chat,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => AppRoutes.chat),
      if (prototypeEnabled)
        GoRoute(
          path: AppRoutes.prototype,
          builder: (_, _) => const PrototypeScreen(),
        ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chat,
                builder: (_, _) => const ConversationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.servers,
                builder: (_, _) => const ServersScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, _) => const ServerFormScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => ServerDetailScreen(
                      serverId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, state) => ServerFormScreen(
                          serverId: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'ai',
                    builder: (_, _) => const AiProvidersScreen(),
                    routes: [
                      for (final type in AiProviderType.values)
                        GoRoute(
                          path: type.name,
                          builder: (_, _) => AiProviderScreen(type: type),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
