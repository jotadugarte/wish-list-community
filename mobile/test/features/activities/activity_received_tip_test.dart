import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/activities/activities_list_screen.dart';
import 'package:wish_list_mobile/features/activities/activity_repository.dart';

void main() {
  group('Activity received gift tip [REQ-ACT-006] [REQ-MOB-001]', () {
    late InMemoryTokenStorage tokenStorage;
    late List<RecordedApiRequest> recorded;

    ApiClient buildClient(ApiResponse Function(RecordedApiRequest req) responder) {
      return ApiClient(
        baseUrl: 'https://api.wishlist.test',
        tokenStorage: tokenStorage,
        transport: (req) async {
          recorded.add(req);
          return responder(req);
        },
      );
    }

    setUp(() async {
      tokenStorage = InMemoryTokenStorage();
      await tokenStorage.saveToken('tok');
      recorded = [];
    });

    test('parses received_gift_tip titles from wishlist JSON [REQ-ACT-006]', () {
      final view = ActivityWishlistView.fromJson({
        'id': 11,
        'activity_id': 7,
        'title': 'Lista Ana',
        'viewer_is_owner': false,
        'owner': {'id': 2, 'username': 'ana'},
        'received_gift_tip': {
          'titles': ['Auriculares', 'Libro'],
        },
      });
      expect(view.receivedGiftTipTitles, ['Auriculares', 'Libro']);
    });

    test('acceptInvite sends hide_received_gift_tip [REQ-ACT-006]', () async {
      final client = buildClient((req) {
        expect(req.method, 'POST');
        expect(req.path, '/api/v1/activities/9/participants/accept');
        expect(req.body?['hide_received_gift_tip'], true);
        return const ApiResponse(statusCode: 200, body: {'participant': {}});
      });
      final repo = ActivityRepository(apiClient: client);
      await repo.acceptInvite(activityId: 9, hideReceivedGiftTip: true);
      expect(recorded, hasLength(1));
    });

    test('createActivity sends hide_received_gift_tip [REQ-ACT-006]', () async {
      final client = buildClient((req) {
        expect(req.method, 'POST');
        expect(req.path, '/api/v1/activities');
        final activity = req.body?['activity'] as Map<String, dynamic>?;
        expect(activity?['hide_received_gift_tip'], true);
        return const ApiResponse(
          statusCode: 201,
          body: {
            'activity': {
              'id': 3,
              'name': 'Navidad',
              'currency': 'CRC',
              'assignment_mode': 'open_gifting',
              'visibility_mode': 'all_participants',
              'reservation_visibility': 'hidden_from_recipient',
              'budget_mode': 'none',
              'status': 'open',
              'needs_dropout_recovery': false,
            },
          },
        );
      });
      final repo = ActivityRepository(apiClient: client);
      await repo.createActivity(
        name: 'Navidad',
        currency: 'CRC',
        assignmentMode: ActivityAssignmentMode.openGifting,
        hideReceivedGiftTip: true,
      );
      expect(recorded, hasLength(1));
    });

    test('fetchActivityWishlists keeps tip titles [REQ-ACT-006]', () async {
      final client = buildClient((req) {
        return const ApiResponse(
          statusCode: 200,
          body: {
            'wishlists': [
              {
                'id': 11,
                'title': 'Lista',
                'activity_id': 7,
                'owner': {'id': 2, 'username': 'ana'},
                'received_gift_tip': {
                  'titles': ['Auriculares'],
                },
              },
            ],
          },
        );
      });
      final repo = ActivityRepository(apiClient: client);
      final lists = await repo.fetchActivityWishlists(activityId: 7);
      expect(lists.first.receivedGiftTipTitles, ['Auriculares']);
    });
  });

  group('ActivitiesListScreen create opt-out [REQ-ACT-006] [FC2A]', () {
    testWidgets('create dialog exposes tip opt-out and sends flag [REQ-ACT-006]', (
      tester,
    ) async {
      final tokenStorage = InMemoryTokenStorage();
      await tokenStorage.saveToken('tok');
      Map<String, dynamic>? createBody;
      final client = ApiClient(
        baseUrl: 'https://api.wishlist.test',
        tokenStorage: tokenStorage,
        transport: (req) async {
          if (req.path == '/api/v1/activities' && req.method == 'GET') {
            return const ApiResponse(statusCode: 200, body: {'activities': []});
          }
          if (req.path == '/api/v1/activities' && req.method == 'POST') {
            createBody = req.body;
            return const ApiResponse(
              statusCode: 201,
              body: {
                'activity': {
                  'id': 42,
                  'name': 'Crear actividad',
                  'currency': 'CRC',
                  'assignment_mode': 'secret_santa',
                  'visibility_mode': 'recipient_only',
                  'reservation_visibility': 'hidden_from_recipient',
                  'budget_mode': 'none',
                  'status': 'open',
                  'needs_dropout_recovery': false,
                  'viewer_status': 'accepted',
                  'viewer_can_manage': true,
                },
              },
            );
          }
          if (req.path == '/api/v1/activities/42') {
            return const ApiResponse(
              statusCode: 200,
              body: {
                'activity': {
                  'id': 42,
                  'name': 'Crear actividad',
                  'currency': 'CRC',
                  'assignment_mode': 'secret_santa',
                  'visibility_mode': 'recipient_only',
                  'reservation_visibility': 'hidden_from_recipient',
                  'budget_mode': 'none',
                  'status': 'open',
                  'needs_dropout_recovery': false,
                  'viewer_status': 'accepted',
                  'viewer_can_manage': true,
                },
              },
            );
          }
          if (req.path.endsWith('/my_assignment')) {
            return const ApiResponse(statusCode: 200, body: {'assignment': null});
          }
          if (req.path.endsWith('/wishlists')) {
            return const ApiResponse(statusCode: 200, body: {'wishlists': []});
          }
          return const ApiResponse(statusCode: 200, body: {});
        },
      );
      final repo = ActivityRepository(apiClient: client);
      final strings = AppStrings.forLocale('es');

      await tester.pumpWidget(
        MaterialApp(
          home: ActivitiesListScreen(
            activityRepository: repo,
            strings: strings,
            tokens: DesignTokens.forConfiguration(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text(strings.activityHideReceivedGiftTipLabel), findsOneWidget);

      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, strings.createActivityButton));
      await tester.pumpAndSettle();

      final activity = createBody?['activity'] as Map<String, dynamic>?;
      expect(activity?['hide_received_gift_tip'], isTrue);
    });
  });
}
