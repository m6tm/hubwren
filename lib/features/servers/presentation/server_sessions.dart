import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/domain_providers.dart';
import '../../permissions/domain/tool_rule.dart';
import '../domain/server_session.dart';

/// État en direct de tous les serveurs.
final serverSessionsProvider = StreamProvider<List<ServerSession>>(
  retry: (_, _) => null,
  (ref) => ref.watch(serverManagerProvider).watch(),
);

/// `null` : le serveur a été supprimé.
final serverSessionProvider = Provider.family<ServerSession?, String>(
  (ref, id) => ref
      .watch(serverSessionsProvider)
      .value
      ?.where((session) => session.server.id == id)
      .firstOrNull,
);

/// Règle de chaque outil d'un serveur, par nom d'outil.
final toolDecisionsProvider =
    StreamProvider.family<Map<String, ToolDecision>, String>(
      retry: (_, _) => null,
      (ref, serverId) => ref
          .watch(toolRuleRepositoryProvider)
          .watchAll()
          .map(
            (rules) => {
              for (final rule in rules)
                if (rule.serverId == serverId)
                  rule.toolName: rule.effectiveDecision,
            },
          ),
    );
