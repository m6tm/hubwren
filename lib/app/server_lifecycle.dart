import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/servers/presentation/network_state.dart';
import 'di/domain_providers.dart';

/// Ouvre les connexions aux serveurs avec l'app, les laisse au repos en
/// arrière-plan et les vérifie au retour.
class ServerLifecycle extends ConsumerStatefulWidget {
  const ServerLifecycle({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ServerLifecycle> createState() => _ServerLifecycleState();
}

class _ServerLifecycleState extends ConsumerState<ServerLifecycle> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    ref.read(serverManagerProvider);
    _listener = AppLifecycleListener(
      onPause: () {
        ref.read(serverManagerProvider).pause();
        unawaited(ref.read(chatEngineProvider).flush());
      },
      onResume: () {
        ref.invalidate(hasNetworkProvider);
        ref.read(serverManagerProvider).resume();
      },
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
