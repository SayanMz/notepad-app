import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notepad/features/note/services/links/link_handler.dart';
import 'package:notepad/features/note/services/links/link_service.dart';
import 'package:notepad/features/note/widgets/editor/draggable_floating_bar.dart';
import 'package:notepad/features/note/widgets/editor/link_menu_bar.dart';

class FakeNoteLinkService extends NoteLinkService {
  NoteLinkActionData? openedData;
  String? copiedText;
  String? sharedText;

  @override
  Future<void> openLink(NoteLinkActionData data) async {
    openedData = data;
  }

  @override
  Future<void> copyText(String text) async {
    copiedText = text;
  }

  @override
  Future<void> shareText(String text) async {
    sharedText = text;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp(
    NoteLinkHandler handler, {
    String link = 'https://example.com',
    bool isDark = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () {
                handler.showHorizontalLinkMenu(context, link, isDark);
              },
              child: const Text('Show Menu'),
            );
          },
        ),
      ),
    );
  }

  testWidgets('NoteLinkHandler manages overlay popup lifecycle', (tester) async {
    final handler = NoteLinkHandler();
    await tester.pumpWidget(buildTestApp(handler));

    expect(handler.activeLink, isNull);
    expect(handler.isPopupActive, isFalse);

    // Calling remove when inactive is a safe no-op
    handler.removeLinkPopup();
    expect(handler.isPopupActive, isFalse);

    await tester.tap(find.text('Show Menu'));
    await tester.pump();

    expect(handler.activeLink, 'https://example.com');
    expect(handler.isPopupActive, isTrue);
    expect(find.byType(DraggableFloatingBar), findsOneWidget);
    expect(find.byType(LinkMenuBar), findsOneWidget);

    handler.removeLinkPopup();
    await tester.pump();

    expect(handler.activeLink, isNull);
    expect(handler.isPopupActive, isFalse);
    expect(find.byType(LinkMenuBar), findsNothing);
  });

  testWidgets(
    'showHorizontalLinkMenu replaces existing popup and positions centered',
    (tester) async {
      final fakeService = FakeNoteLinkService();
      final handler = NoteLinkHandler(linkService: fakeService);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              padding: EdgeInsets.only(top: 24),
            ),
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  return Column(
                    children: [
                      ElevatedButton(
                        onPressed: () => handler.showHorizontalLinkMenu(
                          context,
                          'https://first.com',
                          false,
                        ),
                        child: const Text('First'),
                      ),
                      ElevatedButton(
                        onPressed: () => handler.showHorizontalLinkMenu(
                          context,
                          'tel:+1234567890',
                          true,
                        ),
                        child: const Text('Second'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('First'));
      await tester.pump();
      expect(handler.activeLink, 'https://first.com');
      expect(find.byType(LinkMenuBar), findsOneWidget);

      final bar = tester.widget<DraggableFloatingBar>(
        find.byType(DraggableFloatingBar),
      );
      expect(bar.initialOffset, const Offset(60, 104)); // (400-280)/2, 24+80

      await tester.tap(find.text('Second'));
      await tester.pump();
      expect(handler.activeLink, 'tel:+1234567890');
      expect(find.byType(LinkMenuBar), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);

      handler.removeLinkPopup();
      await tester.pump();
    },
  );

  testWidgets('overlay actions dismiss popup and invoke NoteLinkService', (
    tester,
  ) async {
    final fakeService = FakeNoteLinkService();
    final handler = NoteLinkHandler(linkService: fakeService);

    await tester.pumpWidget(
      buildTestApp(handler, link: 'tel:+15551234567'),
    );

    // Open action
    await tester.tap(find.text('Show Menu'));
    await tester.pump();
    await tester.tap(find.text('Call'));
    await tester.pump();

    expect(handler.isPopupActive, isFalse);
    expect(fakeService.openedData?.type, NoteLinkType.phone);
    expect(fakeService.openedData?.actualLink, 'tel:+15551234567');

    // Copy action
    await tester.tap(find.text('Show Menu'));
    await tester.pump();
    await tester.tap(find.text('Copy'));
    await tester.pump();

    expect(handler.isPopupActive, isFalse);
    expect(fakeService.copiedText, '+15551234567');

    // Share action
    await tester.tap(find.text('Show Menu'));
    await tester.pump();
    await tester.tap(find.text('Share'));
    await tester.pump();

    expect(handler.isPopupActive, isFalse);
    expect(fakeService.sharedText, '+15551234567');
  });

  testWidgets('overlay LinkMenuBar can be dragged to a new position', (
    tester,
  ) async {
    final handler = NoteLinkHandler();
    await tester.pumpWidget(buildTestApp(handler));

    await tester.tap(find.text('Show Menu'));
    await tester.pumpAndSettle();

    final before = tester.getTopLeft(find.byType(LinkMenuBar));
    await tester.drag(find.byIcon(Icons.drag_indicator), const Offset(40, 60));
    await tester.pump();
    final after = tester.getTopLeft(find.byType(LinkMenuBar));

    expect(after.dx, greaterThan(before.dx));
    expect(after.dy, greaterThan(before.dy));

    handler.removeLinkPopup();
    await tester.pump();
  });
}
