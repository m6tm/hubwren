import 'dart:ui';

import 'package:material_ui/material_ui.dart';

const night = Color(0xFF08150F);
const amber = Color(0xFFFFC670);

/// Courbes communes, voir DESIGN.md.
const easeOut = Cubic(.23, 1, .32, 1);
const easeInOut = Cubic(.77, 0, .175, 1);

Color glassFill(Brightness brightness) => brightness == Brightness.dark
    ? const Color(0x14E6FFF1)
    : const Color(0xB3FFFFFF);

Color glassEdge(Brightness brightness) => brightness == Brightness.dark
    ? const Color(0x26E6FFF1)
    : const Color(0x33234F3D);

/// Une plaque de verre. [blur] floute ce qui passe dessous : seulement pour ce
/// qui flotte au-dessus d'un contenu qui défile, car le flou coûte cher.
class Glass extends StatelessWidget {
  const Glass({
    required this.child,
    this.blur = false,
    this.radius = 24,
    this.borderRadius,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.onTap,
    super.key,
  });

  final Widget child;
  final bool blur;
  final double radius;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final shape = borderRadius ?? BorderRadius.circular(radius);
    final tint = theme.colorScheme.surfaceContainer;
    // La lumière vient d'en haut à gauche, comme sur les illustrations.
    final fill = blur
        ? [tint.withValues(alpha: .72), tint.withValues(alpha: .84)]
        : dark
        ? const [Color(0x1FE6FFF1), Color(0x0FE6FFF1)]
        : const [Color(0xD9FFFFFF), Color(0x99FFFFFF)];
    final content = Padding(padding: padding, child: child);
    Widget pane = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fill,
        ),
      ),
      child: CustomPaint(
        foregroundPainter: _Edge(shape, dark: dark),
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null
              ? content
              : InkWell(onTap: onTap, child: content),
        ),
      ),
    );
    pane = ClipRRect(
      borderRadius: shape,
      child: blur
          ? BackdropFilter.grouped(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: pane,
            )
          : pane,
    );
    if (blur) {
      pane = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x59000000) : const Color(0x24204A38),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: pane,
      );
    }
    return Padding(padding: margin, child: pane);
  }
}

/// Le chant du verre : vif en haut à gauche, presque éteint en bas à droite.
class _Edge extends CustomPainter {
  const _Edge(this.shape, {required this.dark});

  final BorderRadius shape;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      shape.toRRect(rect).deflate(.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0x59F2FFF8), Color(0x1AE6FFF1), Color(0x2EE6FFF1)]
              : const [Color(0xFFFFFFFF), Color(0x2E234F3D), Color(0x40234F3D)],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Edge old) => old.shape != shape || old.dark != dark;
}

/// Des lignes réunies sur une même plaque.
class GlassGroup extends StatelessWidget {
  const GlassGroup({required this.children, this.margin, super.key});

  final List<Widget> children;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => Glass(
    margin: margin ?? const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
          child,
        ],
      ],
    ),
  );
}

/// Titre d'une plaque, posé sur le fond.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// Marge d'une liste, sous laquelle passent les barres de verre.
EdgeInsets listPadding(
  BuildContext context, {
  double top = 4,
  double bottom = 16,
}) => EdgeInsets.only(
  top: top,
  bottom: bottom + MediaQuery.paddingOf(context).bottom,
);

/// La forêt derrière le verre. Immobile : seul ce qui agit bouge.
class Backdrop extends StatefulWidget {
  const Backdrop({required this.child, this.brightness, super.key});

  final Widget child;
  final Brightness? brightness;

  static String asset({required bool dark}) =>
      'assets/illustrations/fond_${dark ? 'sombre' : 'clair'}.png';

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> {
  /// Les plaques d'une même page partagent la copie de ce qu'elles floutent.
  final _shared = BackdropKey();

  @override
  Widget build(BuildContext context) {
    final dark =
        (widget.brightness ?? Theme.of(context).brightness) == Brightness.dark;
    return BackdropGroup(
      backdropKey: _shared,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Une petite image étirée : la peindre à chaque image de l'animation
          // coûterait quatre dégradés sur tout l'écran.
          Image.asset(
            Backdrop.asset(dark: dark),
            fit: BoxFit.fill,
            excludeFromSemantics: true,
            gaplessPlayback: true,
            frameBuilder: (_, image, frame, _) => frame == null
                ? CustomPaint(painter: Forest(dark: dark))
                : image,
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Le modèle des images de [Backdrop], affiché tant qu'elles se chargent.
/// Après un changement ici : `flutter test --update-goldens
/// test/app/backdrop_test.dart`.
class Forest extends CustomPainter {
  const Forest({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF11291F), night, Color(0xFF07120D)]
              : const [Color(0xFFF1F7F3), Color(0xFFE6EFE9), Color(0xFFDDE9E1)],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
    void glow(double x, double y, double radius, Color color) {
      final center = Offset(size.width * x, size.height * y);
      final reach = size.shortestSide * radius;
      final circle = Rect.fromCircle(center: center, radius: reach);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(circle),
      );
    }

    if (dark) {
      glow(.05, .1, .95, const Color(0x8C2A6B50));
      glow(1.05, .52, .85, const Color(0x59276B66));
      glow(.72, 1.02, .8, const Color(0x3DC07A1E));
    } else {
      glow(.02, .06, .95, const Color(0xB3BFE0CD));
      glow(1.05, .5, .85, const Color(0x80C5E2DE));
      glow(.72, 1.02, .85, const Color(0x8CFFDFA6));
    }
  }

  @override
  bool shouldRepaint(Forest old) => old.dark != dark;
}
