import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notepad/core/theme/app_colors.dart';
import 'package:notepad/features/note/services/links/link_service.dart';
import 'package:notepad/features/note/widgets/editor/link_menu_bar.dart';

void main() {
  testWidgets(
    'LinkMenuBar displays drag handle, primary label, and triggers callbacks',
    (tester) async {
      bool openCalled = false;
      bool copyCalled = false;
      bool shareCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LinkMenuBar(
              type: NoteLinkType.phone,
              isDark: false,
              onOpen: () => openCalled = true,
              onCopy: () => copyCalled = true,
              onShare: () => shareCalled = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.drag_indicator), findsOneWidget);
      expect(find.byIcon(Icons.phone), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);

      await tester.tap(find.text('Call'));
      expect(openCalled, isTrue);

      await tester.tap(find.text('Copy'));
      expect(copyCalled, isTrue);

      await tester.tap(find.text('Share'));
      expect(shareCalled, isTrue);
    },
  );

  testWidgets('LinkMenuBar renders correct labels and icons for all types', (
    tester,
  ) async {
    final cases = <(NoteLinkType, String, IconData)>[
      (NoteLinkType.phone, 'Call', Icons.phone),
      (NoteLinkType.mail, 'Gmail', Icons.mail),
      (NoteLinkType.calendar, 'Add Event', Icons.edit_calendar),
      (NoteLinkType.web, 'Open', Icons.language),
    ];

    for (final (type, label, icon) in cases) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LinkMenuBar(
              type: type,
              isDark: true,
              onOpen: () {},
              onCopy: () {},
              onShare: () {},
            ),
          ),
        ),
      );

      expect(find.text(label), findsOneWidget);
      expect(find.byIcon(icon), findsOneWidget);
    }
  });

  testWidgets('LinkMenuBar applies light and dark surface colors', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkMenuBar(
            type: NoteLinkType.web,
            isDark: false,
            onOpen: () {},
            onCopy: () {},
            onShare: () {},
          ),
        ),
      ),
    );

    final lightContainer = tester.widget<Container>(find.byType(Container));
    final lightDecoration = lightContainer.decoration as BoxDecoration;
    expect(lightDecoration.color, AppColors.linkPopupSurfaceLight);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LinkMenuBar(
            type: NoteLinkType.web,
            isDark: true,
            onOpen: () {},
            onCopy: () {},
            onShare: () {},
          ),
        ),
      ),
    );

    final darkContainer = tester.widget<Container>(find.byType(Container));
    final darkDecoration = darkContainer.decoration as BoxDecoration;
    expect(darkDecoration.color, AppColors.linkPopupSurfaceDark);
  });
}
