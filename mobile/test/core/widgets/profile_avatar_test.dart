import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/widgets/profile_avatar.dart';

void main() {
  testWidgets('ProfileAvatar shows initials fallback [REQ-USER-005]', (tester) async {
    final tokens = DesignTokens.forConfiguration();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileAvatar(tokens: tokens, initials: 'AW'),
        ),
      ),
    );
    expect(find.byKey(const Key('profile_avatar_initials')), findsOneWidget);
    expect(find.text('AW'), findsOneWidget);
  });
}
