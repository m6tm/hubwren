import 'package:material_ui/material_ui.dart';

import 'glass.dart';

/// Les illustrations, faites dans Canva puis détourées et accordées.
enum Scene {
  nest('nid'),
  message('message'),
  safe('coffre'),
  consent('accord'),
  empty('vide'),
  asleep('sommeil');

  const Scene(this._file);

  final String _file;

  String get asset => 'assets/illustrations/$_file.webp';
}

const unlitNest = 'assets/illustrations/nid_eteint.webp';

/// Une scène et son halo. Le verre a besoin de nuit pour se voir : en clair,
/// elle est posée dans une vitrine sombre.
class Illustration extends StatelessWidget {
  const Illustration(this.scene, {this.height = 200, super.key});

  final Scene scene;
  final double height;

  @override
  Widget build(BuildContext context) {
    final pixels = MediaQuery.devicePixelRatioOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget art = DecoratedBox(
      decoration: BoxDecoration(gradient: halo(dark ? .2 : .32)),
      child: Padding(
        padding: EdgeInsets.all(height * .08),
        child: Image.asset(
          scene.asset,
          height: height * .84,
          cacheHeight: (height * .84 * pixels).round(),
          fit: BoxFit.contain,
        ),
      ),
    );
    if (!dark) {
      art = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height * .18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B3C2E), night],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33204A38),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: art,
      );
    }
    return ExcludeSemantics(child: art);
  }
}

RadialGradient halo(double strength) => RadialGradient(
  colors: [
    amber.withValues(alpha: strength),
    amber.withValues(alpha: strength * .3),
    amber.withValues(alpha: 0),
  ],
  stops: const [0, .45, 1],
  radius: .55,
);

/// L'oiseau, plus ou moins allumé.
class Bird extends StatelessWidget {
  const Bird({required this.height, required this.light, super.key});

  final double height;

  /// De 0, éteint, à 1.
  final Animation<double> light;

  @override
  Widget build(BuildContext context) {
    final cache = (height * MediaQuery.devicePixelRatioOf(context)).round();
    Widget image(String asset, [Animation<double>? opacity]) => Image.asset(
      asset,
      height: height,
      cacheHeight: cache,
      opacity: opacity,
      gaplessPlayback: true,
    );
    return Stack(
      alignment: Alignment.center,
      children: [image(unlitNest), image(Scene.nest.asset, light)],
    );
  }
}

/// L'IA travaille : l'oiseau respire de lumière.
class WorkingBird extends StatefulWidget {
  const WorkingBird({super.key});

  @override
  State<WorkingBird> createState() => _WorkingBirdState();
}

class _WorkingBirdState extends State<WorkingBird>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _light = CurvedAnimation(parent: _breath, curve: Curves.easeInOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.value = 1;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _light.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: night),
      child: Bird(height: 28, light: _light),
    ),
  );
}
