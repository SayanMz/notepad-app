import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

// Shared `BuildContext` helpers used throughout the UI layer.
extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  ColorScheme get colorScheme => theme.colorScheme;
  TextTheme get textTheme => theme.textTheme;
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  Size get screenSize => mediaQuery.size;
  double get viewInsetsBottom => mediaQuery.viewInsets.bottom;
  double get topPadding => mediaQuery.padding.top;
}

Future<void> closeKeyboard() async {
  if (FocusManager.instance.primaryFocus?.hasFocus ?? false) {
    unawaited(SystemChannels.textInput.invokeMethod('TextInput.hide'));
    await Future.delayed(const Duration(milliseconds: 50));
    FocusManager.instance.primaryFocus?.unfocus();
    await Future.delayed(const Duration(milliseconds: 250));
  }
}
