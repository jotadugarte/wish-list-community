import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/login_screen.dart';
import 'package:wish_list_mobile/features/auth/sign_up_screen.dart';

// [REQ-AUTH-005] Auth entry UX: legal external open + press/haptic feedback.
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
  final strings = AppStrings.forLocale('en');

  testWidgets(
    'LoginScreen exposes Terms/Privacy that open via onOpenLegalUri [REQ-AUTH-005]',
    (tester) async {
      final opened = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: LoginScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onAuthenticated: (_) {},
            onOpenLegalUri: (uri) async {
              opened.add(uri);
            },
          ),
        ),
      );

      expect(find.byKey(const Key('login_legal_terms_link')), findsOneWidget);
      expect(find.byKey(const Key('login_legal_privacy_link')), findsOneWidget);
      await tester.tap(find.byKey(const Key('login_legal_terms_link')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('login_legal_privacy_link')));
      await tester.pump();
      expect(opened.length, equals(2));
    },
  );

  testWidgets(
    'SignUpScreen exposes Terms/Privacy that open via onOpenLegalUri [REQ-AUTH-005]',
    (tester) async {
      final opened = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: SignUpScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onRegistered: (_) {},
            onOpenLegalUri: (uri) async {
              opened.add(uri);
            },
          ),
        ),
      );

      expect(find.byKey(const Key('signup_legal_terms_link')), findsOneWidget);
      expect(find.byKey(const Key('signup_legal_privacy_link')), findsOneWidget);
      await tester.tap(find.byKey(const Key('signup_legal_terms_link')));
      await tester.pump();
      expect(opened, isNotEmpty);
    },
  );

  testWidgets(
    'LoginScreen signup_link invokes onPressFeedback [REQ-AUTH-005]',
    (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: LoginScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onAuthenticated: (_) {},
            onPressFeedback: () {
              presses += 1;
            },
          ),
        ),
      );

      final signup = find.byKey(const Key('signup_link'));
      await tester.ensureVisible(signup);
      await tester.tap(signup);
      await tester.pump();
      expect(presses, greaterThanOrEqualTo(1));
    },
  );

  testWidgets(
    'LoginScreen primary submit invokes onPressFeedback [REQ-AUTH-005]',
    (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: LoginScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onAuthenticated: (_) {},
            onPressFeedback: () {
              presses += 1;
            },
          ),
        ),
      );

      final submit = find.byKey(const Key('login_submit_button'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(presses, greaterThanOrEqualTo(1));
    },
  );

  testWidgets(
    'SignUpScreen primary submit invokes onPressFeedback [REQ-AUTH-005]',
    (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: SignUpScreen(
            tokens: tokens,
            strings: strings,
            authRepository: _authRepo(),
            onRegistered: (_) {},
            onPressFeedback: () {
              presses += 1;
            },
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('signup_submit_button')));
      await tester.pump();
      expect(presses, greaterThanOrEqualTo(1));
    },
  );

  testWidgets(
    'LoginScreen keeps signup_link and uses AppStrings (no hardcoded Spanish) [REQ-AUTH-005]',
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
      expect(find.byKey(const Key('signup_link')), findsOneWidget);
      expect(find.text(strings.signUpLink), findsOneWidget);
      expect(find.text('Crear una cuenta'), findsNothing);
    },
  );
}
