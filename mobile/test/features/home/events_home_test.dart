import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/values/pastel_key.dart';
import 'package:wish_list_mobile/features/home/events_home_models.dart';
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

  final mondayStrip = {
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

  ApiClient clientFor(Map<String, dynamic> Function(RecordedApiRequest) body) {
    return ApiClient(
      baseUrl: 'http://example.test',
      tokenStorage: _MemoryTokens(),
      transport: (req) async => ApiResponse(statusCode: 200, body: body(req)),
    );
  }

  testWidgets('events home shows Mon-first strip, empty CTA, and day filter [REQ-MOB-001]', (
    tester,
  ) async {
    final client = clientFor((req) {
      final date = req.queryParams?['date']?.toString() ?? '2026-12-07';
      final cards = date == '2026-12-08'
          ? [
              {
                'wishlist_id': 2,
                'title': 'Martes fiesta',
                'event_date': '2026-12-08',
                'days_until': 1,
                'pastel_key': 'rose',
              },
            ]
          : <Map<String, dynamic>>[];
      return {
        'selected_date': date,
        'empty': cards.isEmpty,
        'weekday_strip': mondayStrip,
        'cards': cards,
      };
    });

    final dark = DesignTokens.forConfiguration(isDark: true);
    await tester.pumpWidget(
      MaterialApp(
        home: EventsHomeScreen(
          tokens: dark,
          strings: AppStrings.forLocale('es'),
          repository: EventsHomeRepository(apiClient: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AMANEE'), findsOneWidget);
    expect(find.text('lun'), findsOneWidget);
    expect(find.text('dom'), findsOneWidget);
    expect(find.textContaining('Aún no hay eventos'), findsOneWidget);
    expect(find.text('Crear lista'), findsOneWidget);

    await tester.tap(find.text('mar'));
    await tester.pumpAndSettle();
    expect(find.text('Martes fiesta'), findsOneWidget);
  });

  test('repository parses events_home payload [REQ-WISH-007]', () async {
    final client = clientFor((_) => {
          'selected_date': '2026-12-07',
          'empty': false,
          'weekday_strip': mondayStrip,
          'cards': [
            {
              'wishlist_id': 9,
              'title': 'Cumple',
              'event_date': '2026-12-07',
              'days_until': 0,
              'pastel_key': 'mint',
            },
          ],
        });
    final feed = await EventsHomeRepository(apiClient: client).fetchFeed();
    expect(feed.cards.single.title, 'Cumple');
    expect(feed.weekdayStrip.dates.first.value, '2026-12-07');
    expect(feed.cards.single.eventDate.value, '2026-12-07');
    expect(feed.weekdayStrip.labelsEs.length, 7);
  });

  test('feed rejects oversized featured_cards arrays [REQ-WISH-007]', () {
    final card = {
      'wishlist_id': 1,
      'title': 'A',
      'event_date': '2026-12-07',
      'days_until': 0,
      'pastel_key': 'mint',
    };
    expect(
      () => EventsHomeFeedData.fromJson({
        'selected_date': '2026-12-07',
        'empty': false,
        'weekday_strip': mondayStrip,
        'cards': [card],
        'featured_cards': [card, card, card],
        'upcoming_cards': <Map<String, dynamic>>[],
      }),
      throwsA(isA<StateError>()),
    );
  });


  test('feed rejects oversized cards before mapping [REQ-WISH-007]', () {
    final card = {
      'wishlist_id': 1,
      'title': 'A',
      'event_date': '2026-12-07',
      'days_until': 0,
      'pastel_key': 'mint',
    };
    expect(
      () => EventsHomeFeedData.fromJson({
        'selected_date': '2026-12-07',
        'empty': false,
        'weekday_strip': mondayStrip,
        'cards': List.generate(PastelKey.maxCards + 1, (_) => card),
      }),
      throwsA(isA<StateError>()),
    );
  });

  test('weekday strip rejects wrong length before mapping [REQ-WISH-007]', () {
    expect(
      () => WeekdayStripData.fromJson({
        'dates': ['2026-12-07'],
        'labels_es': ['lun'],
        'labels_en': ['Mon'],
      }),
      throwsA(isA<StateError>()),
    );
  });
}
