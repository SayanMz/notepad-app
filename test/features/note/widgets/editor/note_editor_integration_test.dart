import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notepad/core/database/app_data.dart';
import 'package:notepad/core/database/notes_repository.dart';
import 'package:notepad/core/theme/app_colors.dart';
import 'package:notepad/features/note/controllers/note_data_controller.dart';
import 'package:notepad/features/note/widgets/editor/draggable_floating_bar.dart';
import 'package:notepad/features/note/widgets/editor/editor.dart';
import 'package:notepad/features/note/widgets/editor/link_menu_bar.dart';
import 'package:notepad/features/note/widgets/status/save_indicator.dart';

class FakeNoteRepository extends NoteRepository {
  FakeNoteRepository() : super.internalForTesting();
  int saveCount = 0;

  @override
  Future<NotesSection?> saveNote({
    required String? noteId,
    required String title,
    required String content,
    String richContent = '',
    bool notify = false,
    double scrollOffset = 0.0,
  }) async {
    saveCount++;
    return NotesSection(title: title, id: 'saved-1');
  }

  @override
  NotesSection? findById(String id) => null;
}

void main() {
  testWidgets('Typing in editor triggers autosave after debounce', (
    tester,
  ) async {
    final repository = FakeNoteRepository();
    final dataController = NoteDataController(noteRepository: repository);
    final quillController = QuillController.basic();
    final focusNode = FocusNode();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SaveIndicator(saveState: dataController.saveState),
              Expanded(
                child: NoteEditor(
                  controller: quillController,
                  focusNode: focusNode,
                  scrollController: ScrollController(),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // 1. Initial state
    expect(find.text('Changes saved'), findsNothing);

    // 2. Simulate typing
    quillController.document.insert(0, 'Typing test');
    dataController.handleEditorChanged(
      title: 'Title',
      document: quillController.document,
      controller: quillController,
      change: null,
    );

    // 3. Trigger the debounce (3 seconds in production)
    await tester.pump(const Duration(seconds: 4));

    // Repository should have been called once
    expect(repository.saveCount, 1);

    // 4. Wait for the "Saved" status feedback timers to finish (0.5s + 3s)
    await tester.pump(const Duration(seconds: 5));

    dataController.dispose();
  });

  testWidgets(
    'NoteEditor contextMenuBuilder renders draggable floating bar with themed buttons',
    (tester) async {
      final quillController = QuillController.basic();
      quillController.document.insert(0, 'Hello selectable text');
      final focusNode = FocusNode();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: NoteEditor(
              controller: quillController,
              focusNode: focusNode,
            ),
          ),
        ),
      );

      final quillEditor = tester.widget<QuillEditor>(find.byType(QuillEditor));
      expect(quillEditor.config.contextMenuBuilder, isNotNull);

      // Select text and build context menu via raw editor state
      focusNode.requestFocus();
      quillController.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 5),
        ChangeSource.local,
      );
      await tester.pump();

      final rawEditorState = tester.state<QuillRawEditorState>(
        find.byType(QuillRawEditor),
      );
      final menuWidget = quillEditor.config.contextMenuBuilder!(
        tester.element(find.byType(NoteEditor)),
        rawEditorState,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(body: menuWidget),
        ),
      );
      await tester.pump();

      expect(find.byType(DraggableFloatingBar), findsOneWidget);
      expect(find.byIcon(Icons.drag_indicator), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(DraggableFloatingBar),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, AppColors.linkPopupSurfaceDark);
    },
  );

  testWidgets(
    'NoteEditor shows LinkMenuBar when focused on collapsed link and hides on expand or unfocus',
    (tester) async {
      final quillController = QuillController.basic();
      quillController.document.insert(0, 'Open link');
      quillController.formatText(
        0,
        9,
        Attribute.fromKeyValue(Attribute.link.key, 'https://example.com'),
      );
      final focusNode = FocusNode();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NoteEditor(
              controller: quillController,
              focusNode: focusNode,
            ),
          ),
        ),
      );

      // Focused + collapsed cursor inside link -> popup shown
      focusNode.requestFocus();
      await tester.pump();
      quillController.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );
      await tester.pump();

      expect(find.byType(DraggableFloatingBar), findsOneWidget);
      expect(find.byType(LinkMenuBar), findsOneWidget);

      // Expanded selection -> popup dismissed
      quillController.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        ChangeSource.local,
      );
      await tester.pump();
      expect(find.byType(LinkMenuBar), findsNothing);

      // Collapsed back -> popup returns
      quillController.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );
      await tester.pump();
      expect(find.byType(LinkMenuBar), findsOneWidget);

      // Unfocus -> popup dismissed
      focusNode.unfocus();
      await tester.pump();
      expect(find.byType(LinkMenuBar), findsNothing);
    },
  );

  testWidgets('NoteEditor customStyleBuilder underlines link attributes', (
    tester,
  ) async {
    final quillController = QuillController.basic();
    final focusNode = FocusNode();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteEditor(
            controller: quillController,
            focusNode: focusNode,
          ),
        ),
      ),
    );

    final quillEditor = tester.widget<QuillEditor>(find.byType(QuillEditor));
    final linkStyle = quillEditor.config.customStyleBuilder!(
      const LinkAttribute('https://example.com'),
    );
    expect(linkStyle.color, Colors.blue);
    expect(linkStyle.decoration, TextDecoration.underline);

    final otherStyle = quillEditor.config.customStyleBuilder!(Attribute.bold);
    expect(otherStyle.decoration, isNull);
  });
}
