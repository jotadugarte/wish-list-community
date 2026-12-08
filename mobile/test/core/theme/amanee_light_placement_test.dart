import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_navigation_shell.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/home/events_home_repository.dart';
import 'package:wish_list_mobile/features/home/events_home_screen.dart';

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

  // [REQ-ARCH-001] [REQ-MOB-001] O1/O3 — AMANEE brand surfaces stay light (#EBF3F6).
  test('AMANEE brand tokens stay light-only with guide fondo [REQ-ARCH-001] [REQ-MOB-001]', () {
    final brand = DesignTokens.amaneeBrand();
    expect(brand.isDark, isFalse);
    expect(brand.bg, equals(const Color(0xFFEBF3F6)));
    expect(brand.surface, equals(const Color(0xFFFFFFFF)));
    expect(brand.primary, equals(const Color(0xFF4A5F30)));
    expect(DesignTokens.pastelCream, equals(const Color(0xFFFFF4DF)));
    expect(DesignTokens.pastelRose, equals(const Color(0xFFEED2CE)));
    expect(DesignTokens.pastelLavender, equals(const Color(0xFFDCD4F8)));
    expect(DesignTokens.pastelMint, equals(const Color(0xFFDCF0C3)));
  });

  // [REQ-ARCH-001] [REQ-MOB-001] O2/O7 — white bottom nav with rounded top corners.
  testWidgets(
    'AppNavigationShell bottom bar is white with rounded top corners [REQ-ARCH-001] [REQ-MOB-001]',
    (tester) async {
      final tokens = DesignTokens.amaneeBrand();
      await tester.pumpWidget(
        MaterialApp(
          home: AppNavigationShell(
            tokens: tokens,
            currentIndex: 0,
            onDestinationSelected: (_) {},
            items: const [
              AppNavDestination(icon: Icons.star_border, label: 'Listas'),
              AppNavDestination(icon: Icons.add_outlined, label: 'Agregar'),
              AppNavDestination(icon: Icons.favorite_border, label: 'Amigos'),
            ],
            body: ColoredBox(color: tokens.bg, child: const SizedBox.expand()),
          ),
        ),
      );

      final bar = tester.widget<Container>(
        find.descendant(
          of: find.byType(AppNavigationShell),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == tokens.surface,
          ),
        ),
      );
      final decoration = bar.decoration! as BoxDecoration;
      expect(decoration.color, equals(const Color(0xFFFFFFFF)));
      final radius = decoration.borderRadius;
      expect(radius, isA<BorderRadius>());
      final br = radius! as BorderRadius;
      expect(br.topLeft.x, greaterThan(0));
      expect(br.topRight.x, greaterThan(0));
      expect(br.bottomLeft.x, equals(0));
      expect(br.bottomRight.x, equals(0));
    },
  );

  // [REQ-MOB-001] [REQ-WISH-007] O1/day circles — white unselected, olive selected.
  testWidgets(
    'EventsHomeScreen day circles are white / selected olive [REQ-MOB-001] [REQ-ARCH-001] [REQ-WISH-007]',
    (tester) async {
      final client = ApiClient(
        baseUrl: 'http://example.test',
        tokenStorage: _MemoryTokens(),
        transport: (_) async => ApiResponse(
          statusCode: 200,
          body: {
            'selected_date': '2026-12-07',
            'empty': true,
            'weekday_strip': strip,
            'cards': <Map<String, dynamic>>[],
            'featured_cards': <Map<String, dynamic>>[],
            'upcoming_cards': <Map<String, dynamic>>[],
          },
        ),
      );
      final tokens = DesignTokens.amaneeBrand();
      await tester.pumpWidget(
        MaterialApp(
          home: EventsHomeScreen(
            tokens: tokens,
            strings: AppStrings.forLocale('es'),
            repository: EventsHomeRepository(apiClient: client),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final selected = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('weekday_chip_circle_0')),
          matching: find.byType(Container),
        ).first,
      );
      final selectedDecoration = selected.decoration! as BoxDecoration;
      expect(selectedDecoration.color, equals(tokens.primary));

      final unselected = tester.widget<Container>(
        find.descendant(
          of: find.byKey(const Key('weekday_chip_circle_1')),
          matching: find.byType(Container),
        ).first,
      );
      final unselectedDecoration = unselected.decoration! as BoxDecoration;
      expect(unselectedDecoration.color, equals(tokens.surface));
    },
  );

  // [REQ-MOB-001] Icon stroke consistency — outlined gift/star/+/heart family.
  testWidgets(
    'AMANEE nav icons use consistent outlined stroke style [REQ-MOB-001] [REQ-ARCH-001]',
    (tester) async {
      final tokens = DesignTokens.amaneeBrand();
      await tester.pumpWidget(
        MaterialApp(
          home: AppNavigationShell(
            tokens: tokens,
            currentIndex: 1,
            onDestinationSelected: (_) {},
            items: const [
              AppNavDestination(icon: Icons.star_border, label: 'Listas'),
              AppNavDestination(icon: Icons.add_outlined, label: 'Agregar'),
              AppNavDestination(icon: Icons.favorite_border, label: 'Amigos'),
            ],
            body: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.byIcon(Icons.star_border), findsOneWidget);
      expect(find.byIcon(Icons.add_outlined), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.byIcon(Icons.star), findsNothing);
      expect(find.byIcon(Icons.favorite), findsNothing);
    },
  );
}
