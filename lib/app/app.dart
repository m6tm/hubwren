import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/errors/failure_text.dart';
import '../core/errors/result.dart';
import '../core/l10n/l10n.dart';
import '../features/settings/presentation/app_lock.dart';
import '../features/settings/presentation/locale_controller.dart';
import 'di/data_providers.dart';
import 'router.dart';
import 'server_lifecycle.dart';
import 'splash.dart';
import 'startup.dart';
import 'theme.dart';

class HubwrenApp extends ConsumerStatefulWidget {
  const HubwrenApp({super.key});

  @override
  ConsumerState<HubwrenApp> createState() => _HubwrenAppState();
}

class _HubwrenAppState extends ConsumerState<HubwrenApp> {
  bool _splash = true;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      children: [
        _content(),
        if (_splash)
          Positioned.fill(
            child: Splash(
              ready: !ref.watch(startupProvider).isLoading,
              onDone: () => setState(() => _splash = false),
            ),
          ),
      ],
    ),
  );

  Widget _content() {
    // Rien d'écrit avant que la langue soit connue.
    return switch (ref.watch(startupProvider)) {
      AsyncValue(isLoading: true) => _app(home: const SplashStill()),
      AsyncValue(:final error?) => _app(
        home: _StartupErrorScreen(
          failure: error is AppFailure
              ? error
              : UnknownFailure('${error.runtimeType}'),
          onRetry: () {
            // Une base qui n'a pas pu s'ouvrir doit être recréée.
            ref
              ..invalidate(databaseProvider)
              ..invalidate(startupProvider);
          },
        ),
      ),
      _ => ServerLifecycle(
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => context.l10n.appTitle,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          locale: ref.watch(localeProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: ref.watch(routerProvider),
          builder: (_, child) => AppLockGate(ready: !_splash, child: child!),
        ),
      ),
    };
  }

  static Widget _app({required Widget home}) => MaterialApp(
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => context.l10n.appTitle,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.startupFailed,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  describe(failure, l10n).message,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: onRetry, child: Text(l10n.actionRetry)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
