import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/art.dart';
import '../../../core/presentation/glass.dart';
import '../../settings/domain/settings_repository.dart';
import 'first_steps.dart';
import 'onboarding_state.dart';

/// Premiers écrans au premier lancement. Ne bloquent rien : « Plus tard »
/// suffit, à chaque page. Toujours de nuit, dans la suite du démarrage.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  static const _pages = 4;

  final _pager = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _leave() =>
      ref.read(onboardingProvider.notifier).move(OnboardingStage.steps);

  void _turnTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pager.jumpToPage(page);
    } else {
      _pager.animateToPage(
        page,
        duration: const Duration(milliseconds: 480),
        curve: easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = ref.watch(firstStepsDoneProvider) ?? const {};
    final next = FirstStep.values.where((s) => !done.contains(s)).firstOrNull;
    final last = _page == _pages - 1;
    return Theme(
      data: buildTheme(Brightness.dark),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBars(Brightness.dark),
        child: PopScope(
          canPop: _page == 0,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _turnTo(_page - 1);
          },
          child: Backdrop(
            brightness: Brightness.dark,
            child: Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
                        child: TextButton(
                          onPressed: () {
                            _leave();
                            context.go(AppRoutes.chat);
                          },
                          child: Text(
                            next == null
                                ? l10n.welcomeClose
                                : l10n.welcomeLater,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView(
                        controller: _pager,
                        onPageChanged: (page) => setState(() => _page = page),
                        children: [
                          _Page(
                            pager: _pager,
                            index: 0,
                            scene: Scene.message,
                            title: l10n.welcomeTitle,
                            text: l10n.welcomeWhat,
                          ),
                          _Page(
                            pager: _pager,
                            index: 1,
                            scene: Scene.safe,
                            title: l10n.welcomeLocalTitle,
                            text: l10n.welcomeLocal,
                          ),
                          _Page(
                            pager: _pager,
                            index: 2,
                            scene: Scene.consent,
                            title: l10n.welcomeConfirmTitle,
                            text: l10n.welcomeConfirm,
                          ),
                          _Page(
                            pager: _pager,
                            index: 3,
                            scene: Scene.nest,
                            title: l10n.welcomeStepsTitle,
                            child: FirstStepsList(beforeOpen: _leave),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Semantics(
                              label: l10n.welcomePage(_page + 1, _pages),
                              child: _Dots(pager: _pager, count: _pages),
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: () {
                              if (!last) return _turnTo(_page + 1);
                              _leave();
                              if (next == null) {
                                context.go(AppRoutes.chat);
                              } else {
                                openStep(context, ref, next);
                              }
                            },
                            child: Text(
                              last ? l10n.welcomeStart : l10n.welcomeNext,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Position du doigt dans les pages, 0 avant la première mise en page.
double _position(PageController pager) =>
    pager.hasClients && pager.position.haveDimensions ? pager.page ?? 0 : 0;

class _Page extends StatelessWidget {
  const _Page({
    required this.pager,
    required this.index,
    required this.scene,
    required this.title,
    this.text,
    this.child,
  });

  final PageController pager;
  final int index;
  final Scene scene;
  final String title;
  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = math.min(
          constraints.maxHeight * (child == null ? .56 : .36),
          (constraints.maxWidth - 32) * .92,
        );
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // La scène suit le doigt un peu plus lentement que le texte.
                AnimatedBuilder(
                  animation: pager,
                  builder: (_, art) {
                    final away = still ? 0.0 : index - _position(pager);
                    return Transform.translate(
                      offset: Offset(-away * constraints.maxWidth * .28, 0),
                      child: Transform.scale(
                        scale: 1 - .14 * away.abs().clamp(0, 1),
                        child: art,
                      ),
                    );
                  },
                  child: Center(child: Illustration(scene, height: height)),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.headlineLarge),
                  ),
                ),
                const SizedBox(height: 12),
                if (text case final text?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Text(
                      text,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ?child,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// La même goutte que la barre d'onglets, étirée par le doigt.
class _Dots extends StatelessWidget {
  const _Dots({required this.pager, required this.count});

  final PageController pager;
  final int count;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(count * 18, 8),
    painter: _DotsPainter(pager, count),
  );
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.pager, this.count) : super(repaint: pager);

  final PageController pager;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / count;
    final rest = Paint()..color = const Color(0x66E6FFF1);
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(Offset((i + .5) * cell, size.height / 2), 3, rest);
    }
    final page = _position(pager).clamp(0.0, count - 1.0);
    final from = page.floorToDouble();
    final t = page - from;
    // L'avant part d'abord, l'arrière rattrape.
    final head = from + Curves.easeOut.transform(t);
    final tail = from + Curves.easeIn.transform(t);
    canvas.drawRRect(
      RRect.fromLTRBR(
        (tail + .5) * cell - 7,
        0,
        (head + .5) * cell + 7,
        size.height,
        const Radius.circular(4),
      ),
      Paint()..color = amber,
    );
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.pager != pager;
}
