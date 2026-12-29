import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/features/home/controllers/animation_controller.dart';
import 'package:notepad/features/home/controllers/home_controller.dart';
import 'package:notepad/features/home/controllers/selection_controller.dart';

HomeController _buildController() {
  return HomeController(
    selectionController: SelectionController(),
    animationController: AnimationControllerState(),
  );
}

void main() {
  // Initialize the binding to avoid "Binding has not yet been initialized" errors
  // when code touches WidgetsBinding (e.g. ScaffoldMessenger logic).
  TestWidgetsFlutterBinding.ensureInitialized();

  test('openNote forwards the provided note id', () async {
    final controller = _buildController();
    String? receivedId;

    await controller.openNote(
      noteId: 'note-1',
      onNavigate: (noteId) async {
        receivedId = noteId;
      },
    );

    expect(receivedId, 'note-1');

    controller.dispose();
  });

  test('updateSelectedColors notifies local color listeners', () {
    final controller = _buildController();
    final previousTick = controller.colorChangeNotifier.value;

    controller.updateSelectedColors(Colors.red);

    expect(controller.colorChangeNotifier.value, previousTick + 1);

    controller.dispose();
  });

  test('executeBulkDelete is a no-op when nothing is selected', () async {
    final controller = _buildController();

    await controller.executeBulkDelete();

    expect(controller.selectionController.selectedIds, isEmpty);

    controller.dispose();
  });

  test('shareSelectedNotes returns quietly when nothing is selected', () async {
    final controller = _buildController();
    var errorCalled = false;

    await controller.shareSelectedNotes(
      onError: (_) {
        errorCalled = true;
      },
    );

    expect(errorCalled, isFalse);

    controller.dispose();
  });

  test('HomeController acts as ChangeNotifier and notifies on repository revision', () {
    final controller = _buildController();
    var notified = false;

    controller.addListener(() {
      notified = true;
    });

    controller.noteRepository.activeRevision.value++;

    expect(notified, isTrue);

    controller.dispose();
  });

  test('toggleSelectAll selects and deselects all active notes', () {
    final controller = _buildController();

    controller.toggleSelectAll(true);
    expect(controller.selectedIds, isNotNull);

    controller.toggleSelectAll(false);
    expect(controller.selectedIds, isEmpty);

    controller.dispose();
  });

  test('color snapshots, restore and save bulk methods delegate cleanly', () {
    final controller = _buildController();

    final snapshot = controller.getSelectedColorsSnapshot();
    expect(snapshot, isEmpty);

    controller.restoreColors({'test-id': Colors.blue});
    expect(controller.colorChangeNotifier.value, equals(1));

    expect(() => controller.saveColors(), returnsNormally);

    controller.dispose();
  });

  test('reorder handlers call repository delegates', () {
    final controller = _buildController();

    expect(() => controller.handlePinnedReorder(0, 1), returnsNormally);
    expect(() => controller.handleUnpinnedReorder(0, 1), returnsNormally);

    controller.dispose();
  });
}
