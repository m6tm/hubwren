import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';

typedef NavItem = ({IconData icon, IconData selected, String label});

/// Barre d'onglets en verre. La goutte de lumière s'étire jusqu'à l'onglet
/// choisi : son bord avant part vite, son bord arrière suit.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    required this.items,
    required this.index,
    required this.onSelected,
    super.key,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final texts = MaterialLocalizations.of(context);
    return Glass(
      blur: true,
      radius: 34,
      padding: const EdgeInsets.all(6),
      // Au-delà, les noms ne tiendraient plus : même limite que Material.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: StretchTrack(
          count: items.length,
          index: index,
          child: Row(
            children: [
              for (final (i, item) in items.indexed)
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    selected: i == index,
                    hint: texts.tabLabel(
                      tabIndex: i + 1,
                      tabCount: items.length,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      // La goutte répond déjà au doigt.
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      onTap: () => onSelected(i),
                      child: _Item(item, selected: i == index),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.item, {required this.selected});

  final NavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(selected ? item.selected : item.icon, size: 24, color: color),
          const SizedBox(height: 2),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Une goutte sous [child], tendue entre deux ressorts. Relancer en plein
/// mouvement garde la vitesse : rien ne saute.
class StretchTrack extends StatefulWidget {
  const StretchTrack({
    required this.count,
    required this.index,
    required this.child,
    super.key,
  });

  final int count;
  final int index;
  final Widget child;

  @override
  State<StretchTrack> createState() => _StretchTrackState();
}

class _StretchTrackState extends State<StretchTrack>
    with TickerProviderStateMixin {
  static final _lead = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 260),
    bounce: .15,
  );
  static final _trail = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 480),
    bounce: .1,
  );

  /// Bords gauche et droit, en nombre d'onglets.
  late final _left = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  late final _right = AnimationController.unbounded(
    vsync: this,
    value: widget.index + 1.0,
  );

  @override
  void didUpdateWidget(StretchTrack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    final left = widget.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _left.value = left;
      _right.value = left + 1;
      return;
    }
    final forward = left > _left.value;
    void run(
      AnimationController edge,
      double target,
      SpringDescription spring,
    ) {
      edge.animateWith(
        SpringSimulation(
          spring,
          edge.value,
          target,
          edge.velocity,
          tolerance: const Tolerance(distance: .002, velocity: .02),
          snapToEnd: true,
        ),
      );
    }

    run(_left, left, forward ? _trail : _lead);
    run(_right, left + 1, forward ? _lead : _trail);
  }

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primaryContainer;
    return CustomPaint(
      painter: DropPainter(
        left: _left,
        right: _right,
        count: widget.count,
        color: color,
        flipped: Directionality.of(context) == TextDirection.rtl,
      ),
      child: widget.child,
    );
  }
}

/// Une goutte de verre teintée. Plus elle s'allonge, plus elle s'amincit : son
/// volume paraît constant.
class DropPainter extends CustomPainter {
  DropPainter({
    required this.left,
    required this.right,
    required this.count,
    required this.color,
    this.flipped = false,
  }) : super(repaint: Listenable.merge([left, right]));

  final Animation<double> left;
  final Animation<double> right;
  final int count;
  final Color color;
  final bool flipped;

  /// Le rectangle de la goutte pour une place de [size].
  static Rect shape(Size size, int count, double left, double right) {
    final cell = size.width / count;
    final stretch = (right - left - 1).clamp(0.0, 2.0);
    final height = size.height * (1 - .2 * stretch.clamp(0.0, 1.0));
    return Rect.fromLTRB(
      left * cell,
      (size.height - height) / 2,
      right * cell,
      (size.height + height) / 2,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (flipped) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final rect = shape(size, count, left.value, right.value);
    final drop = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.shortestSide / 2),
    );
    canvas
      ..drawRRect(
        drop,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, amber, .12)!, color],
          ).createShader(rect),
      )
      ..drawRRect(
        drop.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: .55),
              amber.withValues(alpha: .25),
            ],
          ).createShader(rect),
      );
  }

  @override
  bool shouldRepaint(DropPainter old) =>
      old.color != color || old.count != count || old.flipped != flipped;
}
