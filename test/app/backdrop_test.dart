import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/presentation/glass.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final dark in [true, false]) {
    testWidgets('le fond ${dark ? 'sombre' : 'clair'} suit son modèle', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(180, 390)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          child: CustomPaint(painter: Forest(dark: dark)),
        ),
      );
      await expectLater(
        find.byType(CustomPaint),
        matchesGoldenFile('../../${Backdrop.asset(dark: dark)}'),
      );
    });
  }
}
