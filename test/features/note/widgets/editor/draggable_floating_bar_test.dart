import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notepad/features/note/widgets/editor/draggable_floating_bar.dart';

void main() {
  Widget buildHarness({
    required Offset initialOffset,
    Size childSize = const Size(200, 48),
    EdgeInsets padding = EdgeInsets.zero,
    EdgeInsets viewInsets = EdgeInsets.zero,
    Size screenSize = const Size(400, 800),
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: screenSize,
        padding: padding,
        viewInsets: viewInsets,
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DraggableFloatingBar(
          initialOffset: initialOffset,
          child: SizedBox(
            width: childSize.width,
            height: childSize.height,
            child: const Text('Floating Bar'),
          ),
        ),
      ),
    );
  }

  Positioned findPositioned(WidgetTester tester) {
    return tester.widget<Positioned>(find.byType(Positioned));
  }

  testWidgets('renders child at initialOffset when within screen bounds', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(initialOffset: const Offset(60, 120)),
    );
    await tester.pumpAndSettle();

    final positioned = findPositioned(tester);
    expect(positioned.left, 60);
    expect(positioned.top, 120);
    expect(find.text('Floating Bar'), findsOneWidget);
  });

  testWidgets('clamps negative initialOffset to minimum bounds', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        initialOffset: const Offset(-50, -30),
        padding: const EdgeInsets.only(top: 24),
      ),
    );
    await tester.pumpAndSettle();

    final positioned = findPositioned(tester);
    expect(positioned.left, 8.0);
    expect(positioned.top, 32.0); // topPadding (24) + 8
  });

  testWidgets('clamps oversized initialOffset respecting viewInsetsBottom', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        initialOffset: const Offset(500, 900),
        childSize: const Size(200, 48),
        screenSize: const Size(400, 800),
        viewInsets: const EdgeInsets.only(bottom: 200),
      ),
    );
    await tester.pumpAndSettle();

    final positioned = findPositioned(tester);
    expect(positioned.left, 192.0); // 400 - 200 - 8
    expect(positioned.top, 544.0); // 800 - 200 - 48 - 8
  });

  testWidgets('dragging updates position and clamps to screen edges', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        initialOffset: const Offset(100, 200),
        childSize: const Size(200, 48),
        screenSize: const Size(400, 560),
        padding: const EdgeInsets.only(top: 20),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.text('Floating Bar'), const Offset(50, -40));
    await tester.pump();

    var positioned = findPositioned(tester);
    expect(positioned.left, 150.0);
    expect(positioned.top, 160.0);

    // Drag far beyond bottom-right edge
    await tester.drag(find.text('Floating Bar'), const Offset(500, 500));
    await tester.pump();

    positioned = findPositioned(tester);
    expect(positioned.left, 192.0); // 400 - 200 - 8
    expect(positioned.top, 504.0); // 560 - 48 - 8

    // Drag far beyond top-left edge
    await tester.drag(find.text('Floating Bar'), const Offset(-500, -500));
    await tester.pump();

    positioned = findPositioned(tester);
    expect(positioned.left, 8.0);
    expect(positioned.top, 28.0); // 20 + 8
  });

  testWidgets(
    'updates offset when initialOffset changes before drag, preserves after drag',
    (tester) async {
      await tester.pumpWidget(
        buildHarness(initialOffset: const Offset(50, 100)),
      );
      await tester.pumpAndSettle();
      expect(findPositioned(tester).left, 50.0);
      expect(findPositioned(tester).top, 100.0);

      // Before dragging, prop update moves the bar
      await tester.pumpWidget(
        buildHarness(initialOffset: const Offset(90, 160)),
      );
      await tester.pumpAndSettle();
      expect(findPositioned(tester).left, 90.0);
      expect(findPositioned(tester).top, 160.0);

      // Drag the bar
      await tester.drag(find.text('Floating Bar'), const Offset(20, 30));
      await tester.pump();
      expect(findPositioned(tester).left, 110.0);
      expect(findPositioned(tester).top, 190.0);

      // After dragging, prop update does not snap it back
      await tester.pumpWidget(
        buildHarness(initialOffset: const Offset(20, 40)),
      );
      await tester.pumpAndSettle();
      expect(findPositioned(tester).left, 110.0);
      expect(findPositioned(tester).top, 190.0);
    },
  );

  testWidgets('re-clamps after measuring actual child size wider than default', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        initialOffset: const Offset(150, 100),
        childSize: const Size(320, 60),
        screenSize: const Size(400, 800),
      ),
    );
    await tester.pumpAndSettle();

    final positioned = findPositioned(tester);
    expect(positioned.left, 72.0); // 400 - 320 - 8
    expect(positioned.top, 100.0);
  });

  testWidgets('disposing immediately does not throw in post-frame callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(initialOffset: const Offset(50, 50)),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
