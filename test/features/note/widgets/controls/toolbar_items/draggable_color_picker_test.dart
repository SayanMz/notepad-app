import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/features/note/widgets/controls/toolbar_items/draggable_color_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

void main() {
  testWidgets('DraggableColorPicker renders with initial color', (tester) async {
    Color? changedColor;
    bool dismissRequested = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DraggableColorPicker(
            initialColor: Colors.blue,
            isDark: false,
            onColorChanged: (color) => changedColor = color,
            onDismissRequested: () => dismissRequested = true,
          ),
        ),
      ),
    );

    expect(find.byType(ColorPickerArea), findsOneWidget);
    expect(find.byType(ColorPickerSlider), findsOneWidget);
    expect(changedColor, isNull);
    expect(dismissRequested, isFalse);
  });

  testWidgets('DraggableColorPicker dragging does not crash', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DraggableColorPicker(
            initialColor: Colors.blue,
            isDark: false,
            onColorChanged: (_) {},
            onDismissRequested: () {},
          ),
        ),
      ),
    );

    await tester.drag(find.byType(DraggableColorPicker), const Offset(50, 50));
    await tester.pump();

    expect(find.byType(DraggableColorPicker), findsOneWidget);
  });

  testWidgets('DraggableColorPicker changing color triggers callback', (tester) async {
    Color? changedColor;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DraggableColorPicker(
            initialColor: Colors.blue,
            isDark: false,
            onColorChanged: (color) => changedColor = color,
            onDismissRequested: () {},
          ),
        ),
      ),
    );

    // Tap on the ColorPickerArea to change color
    await tester.tap(find.byType(ColorPickerArea));
    await tester.pump();

    expect(changedColor, isNotNull);
    expect(changedColor, isNot(Colors.blue));
  });

  testWidgets('DraggableColorPicker cannot be dragged below open keyboard',
      (tester) async {
    const screenSize = Size(400, 800);
    const keyboardHeight = 300.0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: screenSize,
          viewInsets: EdgeInsets.only(bottom: keyboardHeight),
        ),
        child: MaterialApp(
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: DraggableColorPicker(
              initialColor: Colors.blue,
              isDark: false,
              onColorChanged: (_) {},
              onDismissRequested: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final initialRect = tester.getRect(find.byType(RepaintBoundary).last);
    final handlePoint = Offset(initialRect.center.dx, initialRect.top + 16);
    await tester.dragFrom(handlePoint, const Offset(0, 500));
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byType(RepaintBoundary).last);
    expect(rect.bottom, lessThanOrEqualTo(screenSize.height - keyboardHeight - 12));
  });

  testWidgets('DraggableColorPicker bounces above keyboard when it pops up',
      (tester) async {
    const screenSize = Size(400, 800);
    const keyboardHeight = 300.0;

    Widget buildWithInset(double bottomInset) {
      return MediaQuery(
        data: MediaQueryData(
          size: screenSize,
          viewInsets: EdgeInsets.only(bottom: bottomInset),
        ),
        child: MaterialApp(
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: DraggableColorPicker(
              initialColor: Colors.blue,
              isDark: false,
              onColorChanged: (_) {},
              onDismissRequested: () {},
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildWithInset(0));
    await tester.pumpAndSettle();

    // Drag picker down by its handle bar while keyboard is closed.
    final pickerRect = tester.getRect(find.byType(RepaintBoundary).last);
    final handlePoint = Offset(pickerRect.center.dx, pickerRect.top + 16);
    await tester.dragFrom(handlePoint, const Offset(0, 220));
    await tester.pumpAndSettle();

    final beforeKeyboard = tester.getRect(find.byType(RepaintBoundary).last);
    expect(beforeKeyboard.bottom, greaterThan(screenSize.height - keyboardHeight));

    // Keyboard suddenly pops up.
    await tester.pumpWidget(buildWithInset(keyboardHeight));
    await tester.pumpAndSettle();

    final afterKeyboard = tester.getRect(find.byType(RepaintBoundary).last);
    expect(afterKeyboard.bottom, lessThanOrEqualTo(screenSize.height - keyboardHeight - 12));
  });
}
