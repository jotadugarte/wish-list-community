import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AppTheme guide pass keeps outlined filled inputs and brand fonts [REQ-MOB-001]', () {
    final theme = AppTheme.build(DesignTokens.forConfiguration());
    expect(theme.inputDecorationTheme.filled, isTrue);
    expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    expect(theme.appBarTheme.titleTextStyle?.fontFamily, equals('Fredoka'));
    expect(theme.textTheme.bodyMedium?.fontFamily, equals('Plus Jakarta Sans'));
  });
}
