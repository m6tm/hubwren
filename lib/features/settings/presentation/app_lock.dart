import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../app/startup.dart';
import '../../../app/theme.dart';
import '../../../core/app_info.dart';
import '../../../core/domain/device_auth.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/art.dart';
import '../../../core/presentation/glass.dart';

/// Absence tolérée avant de redemander l'empreinte : le temps de copier une
/// clé ou de lire un message.
const lockGrace = Duration(minutes: 1);

final lockClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Verrouillage de l'app, éteint tant que l'utilisateur ne le demande pas.
final appLockProvider = NotifierProvider<AppLockController, bool>(
  AppLockController.new,
);

class AppLockController extends Notifier<bool> {
  @override
  bool build() => ref.watch(startupProvider).value?.appLock ?? false;

  Future<DeviceAuthOutcome> ask(AppLocalizations l10n) => ref
      .read(deviceAuthProvider)
      .ask(
        title: l10n.lockPromptTitle,
        reason: l10n.lockPromptReason,
        cancel: l10n.actionCancel,
      );

  /// L'activer comme le retirer demande l'empreinte : sinon, qui tient le
  /// téléphone déverrouillé pourrait l'ôter.
  Future<Result<DeviceAuthOutcome>> change(
    AppLocalizations l10n, {
    required bool enabled,
  }) async {
    final outcome = await ask(l10n);
    if (outcome != DeviceAuthOutcome.granted) return Ok(outcome);
    return switch (await _save(enabled: enabled)) {
      Ok() => Ok(outcome),
      Err(:final failure) => Err(failure),
    };
  }

  /// Le téléphone n'a plus de verrouillage : le réglage ne protège plus rien et
  /// ne doit pas laisser croire le contraire.
  Future<void> drop() => _save(enabled: false);

  Future<Result<void>> _save({required bool enabled}) async {
    final result = await ref
        .read(settingsRepositoryProvider)
        .writeAppLock(enabled: enabled);
    if (result is Ok) state = enabled;
    return result;
  }
}

String? describeAuth(DeviceAuthOutcome outcome, AppLocalizations l10n) =>
    switch (outcome) {
      DeviceAuthOutcome.granted || DeviceAuthOutcome.refused => null,
      DeviceAuthOutcome.tooManyTries => l10n.lockTooManyTries,
      DeviceAuthOutcome.notSetUp => l10n.lockNotSetUp,
      DeviceAuthOutcome.failed => l10n.lockFailed,
    };

/// Recouvre l'app tant que son propriétaire n'est pas reconnu : au lancement,
/// puis après une absence de plus de [lockGrace].
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({required this.ready, required this.child, super.key});

  /// Faux pendant l'écran de démarrage : la fenêtre du système attend.
  final bool ready;
  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  late bool _locked = ref.read(appLockProvider);
  bool _asking = false;
  DateTime? _leftAt;
  String? _problem;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.ready) _askSoon();
  }

  @override
  void didUpdateWidget(AppLockGate old) {
    super.didUpdateWidget(old);
    if (widget.ready && !old.ready) _askSoon();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        // La fenêtre du code peut elle-même passer devant l'app.
        if (!_asking) _leftAt ??= ref.read(lockClockProvider)();
      case AppLifecycleState.resumed:
        final leftAt = _leftAt;
        _leftAt = null;
        if (leftAt == null || !ref.read(appLockProvider)) return;
        final away = ref.read(lockClockProvider)().difference(leftAt);
        // Une durée négative : l'heure du téléphone a été reculée.
        if (!_locked && !away.isNegative && away < lockGrace) return;
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _locked = true);
        _askSoon();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  /// Retour : quitter l'app plutôt que naviguer dessous.
  @override
  Future<bool> didPopRoute() async {
    if (!_locked) return false;
    unawaited(SystemNavigator.pop());
    return true;
  }

  void _askSoon() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) unawaited(_ask());
  });

  Future<void> _ask() async {
    if (!_locked || _asking) return;
    final l10n = context.l10n;
    setState(() {
      _asking = true;
      _problem = null;
    });
    final lock = ref.read(appLockProvider.notifier);
    final outcome = await lock.ask(l10n);
    // Retirer le verrouillage d'un téléphone exige déjà son code : sans lui, il
    // n'y a plus rien à vérifier, et refuser enfermerait dehors pour toujours.
    if (outcome == DeviceAuthOutcome.notSetUp) await lock.drop();
    if (!mounted) return;
    setState(() {
      _asking = false;
      _locked =
          outcome != DeviceAuthOutcome.granted &&
          outcome != DeviceAuthOutcome.notSetUp;
      _problem = describeAuth(outcome, l10n);
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeSemantics(
        excluding: _locked,
        child: ExcludeFocus(excluding: _locked, child: widget.child),
      ),
      Positioned.fill(
        child: AnimatedSwitcher(
          // Couvre d'un coup, découvre en fondu.
          duration: Duration.zero,
          reverseDuration: const Duration(milliseconds: 260),
          switchOutCurve: easeOut,
          child: _locked
              ? _LockScreen(
                  problem: _problem,
                  onUnlock: _asking || !widget.ready ? null : _ask,
                )
              : const SizedBox.shrink(),
        ),
      ),
    ],
  );
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.problem, required this.onUnlock});

  final String? problem;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Theme(
      data: buildTheme(Brightness.dark),
      child: Builder(
        builder: (context) {
          final text = Theme.of(context).textTheme;
          return AnnotatedRegion(
            value: systemBars(Brightness.dark),
            child: Material(
              color: night,
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ExcludeSemantics(
                          child: Bird(
                            height: 150,
                            light: kAlwaysDismissedAnimation,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(appName, style: text.headlineMedium),
                        const SizedBox(height: 8),
                        Semantics(
                          liveRegion: problem != null,
                          child: Text(
                            problem ?? l10n.lockMessage,
                            style: text.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 32),
                        FilledButton.icon(
                          onPressed: onUnlock,
                          icon: const Icon(Icons.fingerprint),
                          label: Text(l10n.lockUnlock),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
