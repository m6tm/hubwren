import 'package:material_ui/material_ui.dart';

import '../core/app_info.dart';
import '../core/presentation/art.dart';
import '../core/presentation/glass.dart';

/// L'oiseau éteint, exactement là où le système l'affiche au lancement.
class SplashStill extends StatelessWidget {
  const SplashStill({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: night,
    child: Center(child: Bird(height: 150, light: kAlwaysDismissedAnimation)),
  );
}

/// Prend la suite de l'écran de démarrage du système : l'oiseau s'allume, le
/// nom apparaît, puis l'app se découvre. Une seule fois, au lancement.
class Splash extends StatefulWidget {
  const Splash({required this.ready, required this.onDone, super.key});

  /// L'app est prête dessous.
  final bool ready;
  final VoidCallback onDone;

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final _time =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1150),
      )..addStatusListener((status) {
        if (status.isCompleted) widget.onDone();
      });

  Animation<double> _part(double from, double to, Curve curve) =>
      CurvedAnimation(
        parent: _time,
        curve: Interval(from, to, curve: curve),
      );

  late final _light = _part(0, .45, Curves.easeInOut);
  late final _name = _part(.2, .6, easeOut);
  late final _leave = _part(.78, 1, easeOut);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(Splash old) {
    super.didUpdateWidget(old);
    _start();
  }

  void _start() {
    if (!widget.ready || _time.isAnimating || _time.isCompleted) return;
    // Sans animations, il ne reste que le fondu de sortie.
    _time.forward(from: _still ? .78 : 0);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.ready) return const SplashStill();
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _time,
        builder: (context, _) => Opacity(
          opacity: 1 - _leave.value,
          child: ColoredBox(
            color: night,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: .9 + .1 * _light.value,
                  child: Container(
                    width: 420,
                    height: 420,
                    decoration: BoxDecoration(
                      gradient: halo(.3 * _light.value),
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 1 + .06 * _light.value + .05 * _leave.value,
                  child: Bird(height: 150, light: _light),
                ),
                if (_name.value > 0)
                  Transform.translate(
                    offset: Offset(0, 138 + 10 * (1 - _name.value)),
                    child: Opacity(
                      opacity: _name.value,
                      child: const Text(
                        appName,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: 'Bricolage',
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.8,
                          color: Color(0xFFF2F8F4),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
