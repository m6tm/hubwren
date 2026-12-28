import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/app/theme.dart';
import 'package:hubwren/core/presentation/glass_nav_bar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    int index, {
    bool still = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.dark),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: Scaffold(
          bottomNavigationBar: GlassNavBar(
            index: index,
            onSelected: (_) {},
            items: const [
              (icon: Icons.looks_one, selected: Icons.looks_one, label: 'a'),
              (icon: Icons.looks_two, selected: Icons.looks_two, label: 'b'),
              (icon: Icons.looks_3, selected: Icons.looks_3, label: 'c'),
            ],
          ),
        ),
      ),
    ),
  );

  (double, double) drop(WidgetTester tester) {
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<DropPainter>()
        .single;
    return (painter.left.value, painter.right.value);
  }

  testWidgets('la goutte s’étire, puis reprend sa taille', (tester) async {
    await show(tester, 0);
    await show(tester, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final (left, right) = drop(tester);
    expect(right - left, greaterThan(1.3));
    await tester.pumpAndSettle();
    expect(drop(tester), (2, 3));
  });

  testWidgets('changer d’avis en plein mouvement ne fait rien sauter', (
    tester,
  ) async {
    await show(tester, 0);
    await show(tester, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final before = drop(tester);
    await show(tester, 0);
    await tester.pump();
    expect(drop(tester).$1, closeTo(before.$1, .05));
    expect(drop(tester).$2, closeTo(before.$2, .05));
    await tester.pumpAndSettle();
    expect(drop(tester), (0, 1));
  });

  testWidgets('animations réduites : elle change de place d’un coup', (
    tester,
  ) async {
    await show(tester, 0, still: true);
    await show(tester, 2, still: true);
    await tester.pump();
    expect(drop(tester), (2, 3));
  });
}
