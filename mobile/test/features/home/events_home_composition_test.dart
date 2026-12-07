import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_navigation_shell.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/widgets/profile_avatar.dart';
import 'package:wish_list_mobile/features/auth/user_profile.dart';
import 'package:wish_list_mobile/features/home/events_home_repository.dart';
import 'package:wish_list_mobile/features/home/events_home_screen.dart';
import 'package:wish_list_mobile/core/values/domain_values.dart';

class _MemoryTokens extends TokenStorage {
  String? _token;
  @override
  Future<void> saveToken(String token) async => _token = token;
  @override
  Future<String?> readToken() async => _token;
  @override
  Future<void> clearToken() async => _token = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final strip = {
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
  };

  List<Map<String, dynamic>> threeCards() => [
        for (var i = 1; i <= 3; i++)
          {
            'wishlist_id': i,
            'title': 'Evento $i',
            'event_date': '2026-12-07',
            'days_until': 0,
            'pastel_key': 'mint',
          },
      ];

  testWidgets(
    'EventsHomeScreen composition: circular chips, featured/proximos, gift, avatar [REQ-MOB-001]',
    (tester) async {
      final client = ApiClient(
        baseUrl: 'http://example.test',
        tokenStorage: _MemoryTokens(),
        transport: (_) async => ApiResponse(
          statusCode: 200,
          body: {
            'selected_date': '2026-12-07',
            'empty': false,
            'weekday_strip': strip,
            'cards': threeCards(),
            'featured_cards': threeCards().take(2).toList(),
            'upcoming_cards': threeCards().skip(2).toList(),
          },
        ),
      );
      final tokens = DesignTokens.forConfiguration(isDark: true);
      final profile = UserProfile(
        id: 1,
        username: UsernameVo('alice_wonder'),
        initials: ProfileInitialsVo('AW'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: EventsHomeScreen(
            tokens: tokens,
            strings: AppStrings.forLocale('es'),
            repository: EventsHomeRepository(apiClient: client),
            currentUser: profile,
            onOpenAccount: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfileAvatar), findsOneWidget);
      expect(find.byKey(const Key('weekday_chip_circle_0')), findsOneWidget);
      expect(find.byKey(const Key('weekday_chip_circle_6')), findsOneWidget);
      expect(find.byKey(const Key('events_featured')), findsOneWidget);
      expect(find.byKey(const Key('events_proximos')), findsOneWidget);
      expect(find.byIcon(Icons.card_giftcard_outlined), findsWidgets);
      expect(find.text('Evento 1'), findsOneWidget);
      expect(find.text('Evento 3'), findsOneWidget);
      final featuredTitle = tester.widget<Text>(find.text('Evento 1'));
      expect(featuredTitle.style?.color, equals(tokens.primary));
    },
  );

  testWidgets(
    'EventsHomeScreen keeps brand/avatar while loading and exposes account menu [REQ-MOB-001] [REQ-USER-005]',
    (tester) async {
      final client = ApiClient(
        baseUrl: 'http://example.test',
        tokenStorage: _MemoryTokens(),
        transport: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return ApiResponse(
            statusCode: 200,
            body: {
              'selected_date': '2026-12-07',
              'empty': true,
              'weekday_strip': strip,
              'cards': <Map<String, dynamic>>[],
              'featured_cards': <Map<String, dynamic>>[],
              'upcoming_cards': <Map<String, dynamic>>[],
            },
          );
        },
      );
      final tokens = DesignTokens.forConfiguration(isDark: true);
      final profile = UserProfile(
        id: 1,
        username: UsernameVo('alice_wonder'),
        initials: ProfileInitialsVo('AW'),
      );
      final strings = AppStrings.forLocale('es');

      await tester.pumpWidget(
        MaterialApp(
          home: EventsHomeScreen(
            tokens: tokens,
            strings: strings,
            repository: EventsHomeRepository(apiClient: client),
            currentUser: profile,
            onAccountMenuSelected: (_) {},
          ),
        ),
      );
      await tester.pump();
      expect(find.text(tokens.appName), findsOneWidget);
      expect(find.byType(ProfileAvatar), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byTooltip(strings.navAccount), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(ProfileAvatar), findsOneWidget);
      expect(find.byTooltip(strings.navAccount), findsOneWidget);
    },
  );

  testWidgets('AppNavigationShell AMANEE tabs use star/+/heart [REQ-MOB-001]', (tester) async {
    final tokens = DesignTokens.forConfiguration();
    final items = [
      AppNavDestination(icon: Icons.star_border, label: 'Listas'),
      AppNavDestination(icon: Icons.add, label: 'Agregar'),
      AppNavDestination(icon: Icons.favorite_border, label: 'Amigos'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: AppNavigationShell(
          tokens: tokens,
          currentIndex: 0,
          onDestinationSelected: (_) {},
          items: items,
          body: const SizedBox.shrink(),
        ),
      ),
    );
    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.list_alt_outlined), findsNothing);
  });
}
