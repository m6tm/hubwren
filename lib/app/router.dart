import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/chat/presentation/conversations_screen.dart';
import '../features/servers/presentation/servers_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../prototype/prototype_screen.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const chat = '/chat';
  static const servers = '/servers';
  static const settings = '/settings';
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
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (_, _) => const SettingsScreen(),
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
