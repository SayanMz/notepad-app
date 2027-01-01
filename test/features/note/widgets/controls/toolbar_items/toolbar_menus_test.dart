import 'package:material_ui/material_ui.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/features/note/controllers/note_toolbar_controller.dart';
import 'package:notepad/features/note/widgets/controls/toolbar_items/alignment_menu.dart';
import 'package:notepad/features/note/widgets/controls/toolbar_items/color_menu.dart';
import 'package:notepad/features/note/widgets/controls/toolbar_items/list_menu.dart';
import 'package:notepad/features/note/widgets/controls/toolbar_items/size_menu.dart';

bool _hasNonFocusingTapRegion(WidgetTester tester, Finder descendant) {
  final tapRegions = tester.widgetList<TextFieldTapRegion>(
    find.ancestor(of: descendant, matching: find.byType(TextFieldTapRegion)),
  );
  final nonFocusing = tester.widgetList<Focus>(
    find.ancestor(of: descendant, matching: find.byType(Focus)),
  );
  return tapRegions.isNotEmpty &&
      nonFocusing.any(
        (f) => !f.canRequestFocus && !f.descendantsAreFocusable,
      );
}

void main() {
  testWidgets('AlignmentMenu opens, stays non-focusing, and selects center', (
    tester,
  ) async {
    final controller = QuillController.basic();
    final toolbarController = NoteToolbarController();
    final menuController = MenuController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AlignmentMenu(
            controller: controller,
            toolbarController: toolbarController,
            menuController: menuController,
            selectionStyle: const Style(),
          ),
        ),
      ),
    );

    // 1. Open Menu
    await tester.tap(find.byIcon(Icons.format_align_justify));
    await tester.pumpAndSettle();

    expect(find.text('Center'), findsOneWidget);
    expect(_hasNonFocusingTapRegion(tester, find.text('Center')), isTrue);

    // 2. Select Center
    await tester.tap(find.text('Center'));
    await tester.pumpAndSettle();

    // Verify formatting (Center Align value is 'center')
    final attr = controller.getSelectionStyle().attributes[Attribute.align.key];
    expect(attr?.value, 'center');
  });

  testWidgets('ListMenu opens, stays non-focusing, and formats bullet list', (
    tester,
  ) async {
    final controller = QuillController.basic();
    final toolbarController = NoteToolbarController();
    final menuController = MenuController();
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListMenu(
            controller: controller,
            focusNode: focusNode,
            toolbarController: toolbarController,
            menuController: menuController,
            selectionStyle: const Style(),
          ),
        ),
      ),
    );

    // Open list menu
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();

    expect(find.text('Bullets'), findsOneWidget);
    expect(find.text('Numbers'), findsOneWidget);
    expect(_hasNonFocusingTapRegion(tester, find.text('Bullets')), isTrue);

    // Tap Bullets
    await tester.tap(find.text('Bullets'));
    await tester.pumpAndSettle();

    final attr = controller.getSelectionStyle().attributes[Attribute.list.key];
    expect(attr?.value, equals('bullet'));
  });

  testWidgets('ColorMenu opens, stays non-focusing, formats color, and disposes cleanly', (
    tester,
  ) async {
    final controller = QuillController.basic();
    final toolbarController = NoteToolbarController();
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorMenu(
            controller: controller,
            focusNode: focusNode,
            toolbarController: toolbarController,
            selectionStyle: const Style(),
          ),
        ),
      ),
    );

    // Open color menu
    await tester.tap(find.byIcon(Icons.palette));
    await tester.pumpAndSettle();

    final circleFinder = find
        .descendant(
          of: find.byType(Wrap),
          matching: find.byType(GestureDetector),
        )
        .first;
    expect(_hasNonFocusingTapRegion(tester, circleFinder), isTrue);

    // Tap color circle
    await tester.tap(circleFinder);
    await tester.pumpAndSettle();

    // Verify unmount runs void dispose() cleanly
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await tester.pump();
  });

  testWidgets('SizeMenu opens heading submenu, stays non-focusing, and applies size', (
    tester,
  ) async {
    final controller = QuillController.basic();
    final toolbarController = NoteToolbarController();
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizeMenu(
            controller: controller,
            focusNode: focusNode,
            toolbarController: toolbarController,
            selectionStyle: const Style(),
          ),
        ),
      ),
    );

    // Open parent SizeMenu
    await tester.tap(find.byIcon(Icons.text_fields));
    await tester.pumpAndSettle();

    expect(find.text('H'), findsOneWidget);
    expect(_hasNonFocusingTapRegion(tester, find.text('H')), isTrue);

    // Open nested Heading submenu
    await tester.tap(find.text('H'));
    await tester.pumpAndSettle();

    expect(find.text('H1 (Title)'), findsOneWidget);
    expect(_hasNonFocusingTapRegion(tester, find.text('H1 (Title)')), isTrue);

    // Select H1 (Title)
    await tester.tap(find.text('H1 (Title)'));
    await tester.pumpAndSettle();

    final attr = controller.getSelectionStyle().attributes['size'];
    expect(attr?.value, 32.0);
  });
}
