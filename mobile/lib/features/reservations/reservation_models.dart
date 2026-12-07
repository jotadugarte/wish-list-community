// Reservation models for Sprint 5.
// Traceability: [REQ-RES-001], [REQ-RES-004]
class ReservationModel {
  final int id;
  final int itemId;
  final int? userId;
  final int? wishlistId;
  final int? activityId;
  final String status;
  final String estimatedDate;
  final String? privateNote;
  final String? itemTitle;
  final String? wishlistTitle;
  final bool warnEventDateExceeded;
  final bool isReserver;
  final GroupCoGiftModel? groupCoGift;

  const ReservationModel({
    required this.id,
    required this.itemId,
    required this.status,
    required this.estimatedDate,
    this.userId,
    this.wishlistId,
    this.activityId,
    this.privateNote,
    this.itemTitle,
    this.wishlistTitle,
    this.warnEventDateExceeded = false,
    this.isReserver = true,
    this.groupCoGift,
  });

  factory ReservationModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! int) {
      throw ArgumentError('Pre-condition failed: reservation id must be int');
    }
    return ReservationModel(
      id: rawId,
      itemId: json['item_id'] as int? ?? 0,
      userId: json['user_id'] as int?,
      wishlistId: json['wishlist_id'] as int?,
      activityId: json['activity_id'] as int?,
      status: json['status'] as String? ?? 'active',
      estimatedDate: json['estimated_date'] as String? ?? '',
      privateNote: json['private_note'] as String?,
      itemTitle: json['item_title'] as String?,
      wishlistTitle: json['wishlist_title'] as String?,
      warnEventDateExceeded: json['warn_event_date_exceeded'] == true,
      isReserver: json['is_reserver'] != false,
      groupCoGift: json['group_co_gift'] is Map<String, dynamic>
          ? GroupCoGiftModel.fromJson(
              json['group_co_gift'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

// Group co-gifting pool payload (UI label via stable label_key → locale/AppStrings).
// Traceability: [REQ-COGIFT-001], [REQ-COGIFT-004]
class GroupCoGiftModel {
  final int id;
  final int reservationId;
  final String status;
  final String labelKey;
  final List<GroupCoGiftMembershipModel> memberships;

  const GroupCoGiftModel({
    required this.id,
    required this.reservationId,
    required this.status,
    required this.labelKey,
    this.memberships = const [],
  });

  factory GroupCoGiftModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! int) {
      throw ArgumentError('Pre-condition failed: group_co_gift id must be int');
    }
    final rawMembers = json['memberships'] as List<dynamic>? ?? const [];
    return GroupCoGiftModel(
      id: rawId,
      reservationId: json['reservation_id'] as int? ?? 0,
      status: json['status'] as String? ?? 'open',
      labelKey: json['label_key'] as String? ?? 'group_co_gifting.label',
      memberships: rawMembers
          .whereType<Map<String, dynamic>>()
          .take(20)
          .map(GroupCoGiftMembershipModel.fromJson)
          .toList(growable: false),
    );
  }
}

class GroupCoGiftMembershipModel {
  final int id;
  final int userId;
  final String? username;
  final String status;
  final bool canInvite;

  const GroupCoGiftMembershipModel({
    required this.id,
    required this.userId,
    required this.status,
    this.username,
    this.canInvite = false,
  });

  factory GroupCoGiftMembershipModel.fromJson(Map<String, dynamic> json) {
    return GroupCoGiftMembershipModel(
      id: json['id'] as int? ?? 0,
      userId: json['user_id'] as int? ?? 0,
      username: json['username'] as String?,
      status: json['status'] as String? ?? 'pending',
      canInvite: json['can_invite'] == true,
    );
  }
}

