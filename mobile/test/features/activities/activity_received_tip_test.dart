import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/features/activities/activity_models.dart';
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
}
