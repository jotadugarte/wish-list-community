import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/email_confirmation_banner.dart';
import 'package:wish_list_mobile/features/auth/profile_settings_screen.dart';
import 'package:wish_list_mobile/core/values/domain_values.dart';
import 'package:wish_list_mobile/features/auth/user_profile.dart';

// [REQ-AUTH-004] Discrete resend banner + no Settings duplicate control.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final tokens = DesignTokens.forConfiguration(typographyId: '01');
  final strings = AppStrings.forLocale('es');

  AuthRepository _repo() {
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

  testWidgets(
    'EmailConfirmationBanner is discrete text+action without heavy box [REQ-AUTH-004]',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: Scaffold(
            body: EmailConfirmationBanner(
              tokens: tokens,
              strings: strings,
              emailConfirmed: false,
              onResend: () async {},
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('email_confirmation_banner_discrete')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('email_confirmation_resend_button')),
        findsOneWidget,
      );
      // Discrete: inline Row, not a padded colored Column card.
      expect(find.byType(Row), findsWidgets);
      final banner = tester.widget<Container>(
        find.byKey(const Key('email_confirmation_banner_discrete')),
      );
      expect(banner.decoration, isNull);
      expect(banner.color, isNull);
    },
  );

  testWidgets(
    'ProfileSettingsScreen does not add a second resend control [REQ-AUTH-004]',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(tokens),
          home: Scaffold(
            body: ProfileSettingsScreen(
              tokens: tokens,
              strings: strings,
              user: UserProfile(
                id: 1,
                username: UsernameVo('unconfirmed'),
                emailConfirmed: false,
              ),
              authRepository: _repo(),
              onSignedOut: () async {},
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('email_confirmation_resend_button')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('email_confirmation_banner')),
        findsNothing,
      );
    },
  );
}
