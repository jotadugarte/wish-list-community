import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/login_screen.dart';
import 'package:wish_list_mobile/features/auth/sign_up_screen.dart';

// [REQ-MOB-001] O3A/O9A — Fredoka/Plus Jakarta must resolve via google_fonts on auth.
AuthRepository _authRepo() {
  final storage = InMemoryTokenStorage();
  return AuthRepository(
    apiClient: ApiClient(
      baseUrl: 'https://api.wishlist.test',
      tokenStorage: storage,
      transport: (_) async => const ApiResponse(statusCode: 200, body: {}),
    ),
    tokenStorage: storage,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final tokens = DesignTokens.forConfiguration(typographyId: '01');
  final stringsEs = AppStrings.forLocale('es');
  final stringsEn = AppStrings.forLocale('en');

  group('AMANEE Flutter auth fonts + skin [REQ-MOB-001]', () {
    test('AppTheme resolves Fredoka / Plus Jakarta Sans through google_fonts [REQ-MOB-001]', () {
      final theme = AppTheme.build(tokens);
      final heading = theme.appBarTheme.titleTextStyle?.fontFamily;
      final body = theme.textTheme.bodyMedium?.fontFamily;

      expect(tokens.headingFontFamily, equals('Fredoka'));
      expect(tokens.bodyFontFamily, equals('Plus Jakarta Sans'));
      expect(
        heading,
        equals(GoogleFonts.fredoka().fontFamily),
        reason: 'heading must use google_fonts Fredoka, not a bare family name',
      );
      expect(
        body,
        equals(GoogleFonts.plusJakartaSans().fontFamily),
        reason: 'body must use google_fonts Plus Jakarta Sans',
      );
    });

    testWidgets(
      'LoginScreen fields/buttons are visibly styled and use AppStrings (no hardcoded Spanish) [REQ-MOB-001]',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(tokens),
            home: LoginScreen(
              tokens: tokens,
              strings: stringsEn,
              authRepository: _authRepo(),
              onAuthenticated: (_) {},
            ),
          ),
        );

        final email = tester.widget<TextField>(find.byKey(const Key('login_email_field')));
        final password = tester.widget<TextField>(find.byKey(const Key('login_password_field')));
        expect(email.decoration?.filled, isTrue);
        expect(password.decoration?.filled, isTrue);
        expect(email.decoration?.border, isA<OutlineInputBorder>());
        expect(password.decoration?.border, isA<OutlineInputBorder>());

        final submit = tester.widget<ElevatedButton>(find.byKey(const Key('login_submit_button')));
        final shape = submit.style?.shape?.resolve(<WidgetState>{});
        expect(shape, isA<RoundedRectangleBorder>());

        expect(find.text(stringsEn.signInTitle), findsOneWidget);
        expect(find.text('Iniciar Sesión'), findsNothing);
      },
    );

    testWidgets(
      'SignUpScreen mirrors auth skin and uses localized AppStrings [REQ-MOB-001]',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(tokens),
            home: SignUpScreen(
              tokens: tokens,
              strings: stringsEs,
              authRepository: _authRepo(),
              onRegistered: (_) {},
            ),
          ),
        );

        final email = tester.widget<TextField>(find.byKey(const Key('signup_email_field')));
        expect(email.decoration?.filled, isTrue);
        expect(email.decoration?.border, isA<OutlineInputBorder>());
        expect(find.text(stringsEs.signUpTitle), findsOneWidget);
      },
    );
  });
}
