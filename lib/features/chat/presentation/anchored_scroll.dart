import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

// Le fil est une liste inversée : son bas est la position zéro, il suit donc
// seul la réponse qui s'écrit. Si l'utilisateur est remonté, la croissance du
// dernier élément est compensée dans la même mise en page : rien ne bouge.

/// Croissance du dernier élément, pas encore compensée.
class ScrollAnchor {
  double _growth = 0;

  double _take() {
    final growth = _growth;
    _growth = 0;
    return growth;
  }
}

class AnchoredScrollPhysics extends ScrollPhysics {
  const AnchoredScrollPhysics(this.anchor, {super.parent});

  /// En deçà, l'utilisateur est considéré en bas.
  static const bottom = 24.0;

  final ScrollAnchor anchor;

  @override
  AnchoredScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      AnchoredScrollPhysics(anchor, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final growth = anchor._take();
    final position = super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
    return oldPosition.pixels > bottom ? position + growth : position;
  }
}

/// À placer autour du dernier élément de la liste.
class GrowthReporter extends SingleChildRenderObjectWidget {
  const GrowthReporter({required this.anchor, super.child, super.key});

  final ScrollAnchor anchor;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderGrowth(anchor);

  @override
  void updateRenderObject(BuildContext context, RenderGrowth renderObject) =>
      renderObject.anchor = anchor;
}

class RenderGrowth extends RenderProxyBox {
  RenderGrowth(this.anchor);

  ScrollAnchor anchor;
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    if (_height case final height?) anchor._growth += size.height - height;
    _height = size.height;
  }
}
