import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/activities/activity_repository.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/gifts/gift_repository.dart';
import 'package:wish_list_mobile/features/notifications/notification_repository.dart';
import 'package:wish_list_mobile/features/notifications/push_registration.dart';
import 'package:wish_list_mobile/features/reservations/reservation_repository.dart';
import 'package:wish_list_mobile/features/share/deep_link_router.dart';
import 'package:wish_list_mobile/features/share/last_wishlist_memory.dart';
import 'package:wish_list_mobile/features/share/share_intent_coordinator.dart';
import 'package:wish_list_mobile/features/share/share_intent_source.dart';
import 'package:wish_list_mobile/features/social/social_repository.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_repository.dart';
import 'package:wish_list_mobile/main.dart';

class _MemToken extends TokenStorage {
  String? _t;
  @override
  Future<void> saveToken(String token) async => _t = token;
  @override
  Future<String?> readToken() async => _t;
  @override
  Future<void> clearToken() async => _t = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('post-login shell shows AMANEE, 3 tabs, and events home [REQ-MOB-001]', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final memory = LastWishlistMemory(await SharedPreferences.getInstance());
    final tokens = _MemToken();
    final client = ApiClient(
      baseUrl: 'https://api.wishlist.test',
      tokenStorage: tokens,
      transport: (req) async {
        if (req.path == '/api/v1/session' && req.method == 'POST') {
          return const ApiResponse(
            statusCode: 201,
            body: {
              'token': 't',
              'user': {'id': 1, 'username': 'u', 'created_at': '2026-11-25T10:00:00Z'},
            },
          );
        }
        if (req.path == '/api/v1/events_home') {
          return const ApiResponse(
            statusCode: 200,
            body: {
              'selected_date': '2026-12-07',
              'empty': true,
              'weekday_strip': {
                'dates': [
                  '2026-12-07',
                  '2026-12-08',
                  '2026-12-09',
                  '2026-12-10',
                  '2026-12-11',
                  '2026-12-12',
                  '2026-12-13',
                ],
                'labels_es': ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'],
                'labels_en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
              },
              'cards': [],
            },
          );
        }
        if (req.path == '/api/v1/me') {
          return const ApiResponse(
            statusCode: 200,
            body: {
              'id': 1,
              'username': 'u',
              'email_address': 'u@example.com',
              'locale': 'es',
              'time_zone': 'UTC',
              'email_confirmed': true,
            },
          );
        }
        return const ApiResponse(statusCode: 200, body: {});
      },
    );

    await tester.pumpWidget(
      WishListApp(
        tokens: DesignTokens.forConfiguration(),
        authRepository: AuthRepository(apiClient: client, tokenStorage: tokens),
        socialRepository: SocialRepository(apiClient: client),
        wishlistRepository: WishlistRepository(apiClient: client),
        reservationRepository: ReservationRepository(apiClient: client),
        giftRepository: GiftRepository(apiClient: client),
        notificationRepository: NotificationRepository(apiClient: client),
        activityRepository: ActivityRepository(apiClient: client),
        pushRegistration: PushRegistration(
          tokenSource: FakePushTokenSource(null),
          bindSession: (_) async {},
          clearSession: () async {},
        ),
        shareCoordinator: ShareIntentCoordinator(
          memory: memory,
          isLoggedIn: () => true,
          loadOwnedWishlistIds: () async => {},
        ),
        shareIntentSource: FakeShareIntentSource(),
        deepLinkRouter: DeepLinkRouter(allowedHosts: {'staging.wishlist.local'}),
        appLinks: null,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login_email_field')), 'u@example.com');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'Password123!');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    final s = AppStrings.forLocale('es');
    expect(find.text('AMANEE'), findsWidgets);
    expect(find.text(s.navWishlists), findsOneWidget);
    expect(find.text(s.navAdd), findsOneWidget);
    expect(find.text(s.navFriends), findsOneWidget);
    expect(find.text(s.eventsHomeHeading), findsOneWidget);
    expect(find.text('lun'), findsOneWidget);
  });
}
