import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/features/gifts/gift_models.dart';
import 'package:wish_list_mobile/features/reservations/reservation_models.dart';

// Repository for secret reservations and My Reservations.
// Traceability: [REQ-RES-001], [REQ-RES-004], [REQ-RES-006], [REQ-GIFT-001]
class ReservationRepository {
  static const int maxList = 200;

  final ApiClient apiClient;

  const ReservationRepository({required this.apiClient});


  // [REQ-RES-001] Creates a reservation on an item.
  Future<ReservationModel> create({
    required int itemId,
    required String estimatedDate,
    String? privateNote,
  }) async {
    if (itemId <= 0) {
      throw ArgumentError('Pre-condition failed: itemId must be > 0');
    }
    final cleaned = estimatedDate.trim();
    if (cleaned.isEmpty) {
      throw ArgumentError('Pre-condition failed: estimatedDate required');
    }
    final response = await apiClient.request(
      method: 'POST',
      path: '/api/v1/items/$itemId/reservations',
      body: {
        'reservation': {
          'estimated_date': cleaned,
          'private_note': ?privateNote,
        },
      },
    );
    return ReservationModel.fromJson(
      response.body['reservation'] as Map<String, dynamic>,
    );
  }

  // [REQ-RES-006] Extends estimated_date (and optional note).
  Future<ReservationModel> extend({
    required int reservationId,
    required String estimatedDate,
    String? privateNote,
  }) async {
    if (reservationId <= 0) {
      throw ArgumentError('Pre-condition failed: reservationId must be > 0');
    }
    final response = await apiClient.request(
      method: 'PATCH',
      path: '/api/v1/reservations/$reservationId',
      body: {
        'reservation': {
          'estimated_date': estimatedDate.trim(),
          'private_note': ?privateNote,
        },
      },
    );
    return ReservationModel.fromJson(
      response.body['reservation'] as Map<String, dynamic>,
    );
  }

  // [REQ-RES-001] Voluntary cancel.
  Future<void> cancel({required int reservationId}) async {
    if (reservationId <= 0) {
      throw ArgumentError('Pre-condition failed: reservationId must be > 0');
    }
    await apiClient.request(
      method: 'DELETE',
      path: '/api/v1/reservations/$reservationId',
    );
  }

  // [REQ-RES-004] [REQ-GIFT-001] One GET returns holds + open gifts.
  Future<({List<ReservationModel> reservations, List<GiftModel> openGifts})>
      fetchMineWithOpenGifts() async {
    final response = await apiClient.request(
      method: 'GET',
      path: '/api/v1/my_reservations',
    );
    final rawHolds = response.body['reservations'] as List<dynamic>? ?? const [];
    final rawGifts = response.body['open_gifts'] as List<dynamic>? ?? const [];
    final reservations = rawHolds
        .whereType<Map<String, dynamic>>()
        .take(maxList)
        .map(ReservationModel.fromJson)
        .toList(growable: false);
    final openGifts = rawGifts
        .whereType<Map<String, dynamic>>()
        .take(maxList)
        .map(GiftModel.fromJson)
        .toList(growable: false);
    return (reservations: reservations, openGifts: openGifts);
  }

  // [REQ-RES-004] Lists active/grace reservations for the current user.
  Future<List<ReservationModel>> fetchMine() async {
    final bundle = await fetchMineWithOpenGifts();
    return bundle.reservations;
  }

  // [REQ-GIFT-001] Lists open gifts returned alongside my_reservations.
  Future<List<GiftModel>> fetchMineOpenGifts() async {
    final bundle = await fetchMineWithOpenGifts();
    return bundle.openGifts;
  }

  // [REQ-COGIFT-002] Creates a shared-gift pool on the caller's reservation.
  Future<GroupCoGiftModel> createGroupCoGift({required int reservationId}) async {
    if (reservationId <= 0) {
      throw ArgumentError('Pre-condition failed: reservationId must be > 0');
    }
    final response = await apiClient.request(
      method: 'POST',
      path: '/api/v1/reservations/$reservationId/group_co_gifts',
    );
    return GroupCoGiftModel.fromJson(
      response.body['group_co_gift'] as Map<String, dynamic>,
    );
  }

  // [REQ-COGIFT-002] Invites a friend with list access into the pool.
  Future<void> inviteToGroupCoGift({
    required int groupCoGiftId,
    required int inviteeId,
  }) async {
    if (groupCoGiftId <= 0 || inviteeId <= 0) {
      throw ArgumentError('Pre-condition failed: ids must be > 0');
    }
    await apiClient.request(
      method: 'POST',
      path: '/api/v1/group_co_gifts/$groupCoGiftId/invite',
      body: {'invitee_id': inviteeId},
    );
  }

  // [REQ-COGIFT-002] Accepts a pending shared-gift membership.
  Future<void> acceptGroupCoGiftMembership({required int membershipId}) async {
    if (membershipId <= 0) {
      throw ArgumentError('Pre-condition failed: membershipId must be > 0');
    }
    await apiClient.request(
      method: 'POST',
      path: '/api/v1/group_co_gift_memberships/$membershipId/accept',
    );
  }

  // [REQ-COGIFT-003] Leaves an accepted shared-gift membership.
  Future<void> leaveGroupCoGift({required int groupCoGiftId}) async {
    if (groupCoGiftId <= 0) {
      throw ArgumentError('Pre-condition failed: groupCoGiftId must be > 0');
    }
    await apiClient.request(
      method: 'POST',
      path: '/api/v1/group_co_gifts/$groupCoGiftId/leave',
    );
  }
}

