import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/auth/account_restore_screen.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/login_screen.dart';
import 'package:wish_list_mobile/features/auth/sign_up_screen.dart';

// [REQ-AUTH-002] [REQ-AUTH-005] Password eye toggle + retain password on terms failure.
AuthRepository _authRepo({ApiResponse? signupResponse}) {
  final storage = InMemoryTokenStorage();
  return AuthRepository(
    apiClient: ApiClient(
      baseUrl: 'https://api.wishlist.test',
      tokenStorage: storage,
      transport: (request) async {
        if (request.path.contains('signup')) {
          return signupResponse ??
              const ApiResponse(
                statusCode: 422,
                body: {
                  'errors': [
                    'Debes aceptar los Términos de Uso para crear una cuenta',
                  ],
                },
              );
        }
        return const ApiResponse(statusCode: 200, body: {});
      },
    ),
    tokenStorage: storage,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final tokens = DesignTokens.forConfiguration(typographyId: '01');
  final strings = AppStrings.forLocale('es');

  testWidgets(
    'SignUpScreen password eye toggles obscureText [REQ-AUTH-005]',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: SignUpScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onRegistered: (_) {},
          ),
        ),
      );

      final fieldFinder = find.byKey(const Key('signup_password_field'));
      expect(fieldFinder, findsOneWidget);
      expect(
        tester.widget<TextField>(fieldFinder).obscureText,
        isTrue,
      );

      final toggle = find.byKey(const Key('signup_password_visibility_toggle'));
      expect(toggle, findsOneWidget);
      await tester.tap(toggle);
      await tester.pump();
      expect(
        tester.widget<TextField>(fieldFinder).obscureText,
        isFalse,
      );
    },
  );

  testWidgets(
    'LoginScreen and AccountRestoreScreen expose password visibility toggles [REQ-AUTH-005]',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: LoginScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onAuthenticated: (_) {},
          ),
        ),
      );
      expect(
        find.byKey(const Key('login_password_visibility_toggle')),
        findsOneWidget,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: AccountRestoreScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onRestored: (_) {},
          ),
        ),
      );
      expect(
        find.byKey(const Key('restore_password_visibility_toggle')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SignUpScreen keeps password after terms_required failure [REQ-AUTH-002]',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: SignUpScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onRegistered: (_) {},
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('signup_email_field')),
        'nueva@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('signup_username_field')),
        'nueva_cuenta',
      );
      await tester.enterText(
        find.byKey(const Key('signup_password_field')),
        'SecurePassword123!',
      );
      await tester.tap(find.byKey(const Key('signup_submit_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final passwordField = tester.widget<TextField>(
        find.byKey(const Key('signup_password_field')),
      );
      expect(passwordField.controller?.text, equals('SecurePassword123!'));
      expect(find.textContaining('Términos'), findsWidgets);
    },
  );
}
