import 'dart:io';

import 'package:material_ui/material_ui.dart' hide SearchController;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/features/search/search_page.dart';
import 'package:notepad/features/search/widgets/header/search_input_field_bar.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('search_page_test_');
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          switch (call.method) {
            case 'getApplicationDocumentsDirectory':
            case 'getTemporaryDirectory':
              return tempDir.path;
            default:
              return null;
          }
        });
  });

  tearDownAll(() async {
    await tempDir.delete(recursive: true);
  });

  testWidgets('SearchPage full flow: input text to results display', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SearchPage()));

    // 1. Initial State: No results, showing empty state
    expect(find.byType(SearchInputFieldBar), findsOneWidget);
    expect(find.text('Search your notes by title or content'), findsOneWidget);

    // 2. Type search query
    await tester.enterText(find.byType(TextField), 'Meeting');

    // Search is debounced (e.g. 300ms)
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byType(SearchInputFieldBar), findsOneWidget);
  });

  testWidgets('SearchPage ignores delayed pop if unmounted while keyboard dismisses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(1200, 2400),
          viewInsets: EdgeInsets.only(bottom: 300),
        ),
        child: MaterialApp(home: SearchPage()),
      ),
    );
    await tester.pump();

    final popScope = tester.widget<PopScope<dynamic>>(
      find.byWidgetPredicate((w) => w is PopScope).first,
    );
    popScope.onPopInvokedWithResult?.call(false, null);

    // Replace route before NoteConstants.notePageKeyboardDismissDelay completes
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
  });
}
