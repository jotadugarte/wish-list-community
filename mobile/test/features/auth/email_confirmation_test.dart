import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/email_confirmation_banner.dart';

void main() {
  group('Email confirmation Flutter gates [REQ-AUTH-004] [REQ-MOB-001]', () {
    late InMemoryTokenStorage tokenStorage;
    late List<RecordedApiRequest> recorded;

    ApiClient clientWith(
      ApiResponse Function(RecordedApiRequest req) responder,
    ) {
      return ApiClient(
        baseUrl: 'https://api.wishlist.test',
        tokenStorage: tokenStorage,
        transport: (req) async {
          recorded.add(req);
          return responder(req);
        },
      );
    }

    setUp(() {
      tokenStorage = InMemoryTokenStorage();
      recorded = [];
    });

    test('UserProfile parses email_confirmed from /me [REQ-AUTH-004]', () {
      final unconfirmed = UserProfile.fromJson({
        'id': 1,
        'username': 'new_user',
        'email_confirmed': false,
      });
      expect(unconfirmed.emailConfirmed, isFalse);

      final confirmed = UserProfile.fromJson({
        'id': 2,
        'username': 'old_user',
        'email_confirmed': true,
      });
      expect(confirmed.emailConfirmed, isTrue);
    });

    test('signUp leaves emailConfirmed false and password reset still hits /passwords only [REQ-AUTH-004] O6A', () async {
      final client = clientWith((req) {
        if (req.path == '/api/v1/signup') {
          return const ApiResponse(
            statusCode: 201,
            body: {
              'token': 'tok',
              'user': {
                'id': 9,
                'username': 'fresh_user',
                'email_confirmed': false,
              },
            },
          );
        }
        if (req.path == '/api/v1/passwords') {
          return const ApiResponse(
            statusCode: 200,
            body: {'message': 'ok'},
          );
        }
        fail('unexpected ${req.path}');
      });
      final repo = AuthRepository(apiClient: client, tokenStorage: tokenStorage);

      final user = await repo.signUp(
        rawEmail: 'fresh@example.com',
        rawUsername: 'fresh_user',
        password: 'Password123!',
        locale: 'es',
        timeZone: 'UTC',
        termsAccepted: true,
      );
      expect(user.emailConfirmed, isFalse);

      await repo.requestPasswordReset('fresh@example.com');
      expect(
        recorded.where((r) => r.path == '/api/v1/passwords').length,
        equals(1),
      );
      expect(
        recorded.any((r) => r.path.contains('email_confirmation')),
        isFalse,
      );
    });

    test('resendConfirmationEmail posts /api/v1/email_confirmation/resend [REQ-AUTH-004] O5A', () async {
      await tokenStorage.saveToken('bearer');
      final client = clientWith((req) {
        expect(req.method, equals('POST'));
        expect(req.path, equals('/api/v1/email_confirmation/resend'));
        return const ApiResponse(
          statusCode: 200,
          body: {'message': 'sent'},
        );
      });
      final repo = AuthRepository(apiClient: client, tokenStorage: tokenStorage);
      final msg = await repo.resendConfirmationEmail();
      expect(msg, equals('sent'));
    });

    testWidgets('banner shows resend for unconfirmed and hides when confirmed [REQ-AUTH-004] O5A', (tester) async {
      final tokens = DesignTokens.forConfiguration();
      final strings = AppStrings.forLocale('es');
      var resent = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmailConfirmationBanner(
              tokens: tokens,
              strings: strings,
              emailConfirmed: false,
              onResend: () async {
                resent = true;
              },
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('email_confirmation_banner_discrete')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('email_confirmation_resend_button')));
      await tester.pump();
      expect(resent, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmailConfirmationBanner(
              tokens: tokens,
              strings: strings,
              emailConfirmed: true,
              onResend: () async {},
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('email_confirmation_banner_discrete')),
        findsNothing,
      );
    });

    testWidgets('social lock panel explains blocked social entry [REQ-AUTH-004] O2A', (tester) async {
      final tokens = DesignTokens.forConfiguration();
      final strings = AppStrings.forLocale('es');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmailConfirmationSocialLock(
              tokens: tokens,
              strings: strings,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('email_confirmation_social_lock')), findsOneWidget);
      expect(find.text(strings.emailConfirmSocialLock), findsOneWidget);
    });
  });
}
