import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/features/search/widgets/results/drag_handle.dart';

void main() {
  testWidgets('SearchDragHandle renders custom painter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: DragHandle())),
    );

    // Verify that the handle specifically contains its custom painter.
    // We use a descendant finder because Scaffold/Material can introduce other CustomPaints.
    expect(find.byType(DragHandle), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DragHandle),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );
  });
}
