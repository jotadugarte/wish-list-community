import 'package:wish_list_mobile/core/values/domain_values.dart';

// Immutable model representing an authenticated user's profile from /api/v1.
// Traceability: [REQ-USER-001], [REQ-USER-002], [REQ-USER-003], [REQ-USER-005]
class UserProfile {
  final int id;
  final UsernameVo username;
  final EmailAddressVo? email;
  final String locale;
  final String timeZone;
  final bool emailConfirmed;
  final ProfileInitialsVo initials;
  final AbsoluteMediaUrlVo? photoUrl;

  const UserProfile({
    required this.id,
    required this.username,
    this.email,
    this.locale = 'es',
    this.timeZone = 'UTC',
    this.emailConfirmed = true,
    this.initials = ProfileInitialsVo.unknown,
    this.photoUrl,
  });

  // [REQ-USER-001] [REQ-AUTH-004] [REQ-USER-005] Parses user JSON from session or /me.
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    if (rawId is! int) {
      throw ArgumentError('Pre-condition failed: user id must be int');
    }
    final rawEmail = json['email_address'] as String?;
    final username = UsernameVo(json['username'] as String);
    final rawInitials = (json['initials'] as String?)?.trim();
    return UserProfile(
      id: rawId,
      username: username,
      email: (rawEmail != null && rawEmail.isNotEmpty)
          ? EmailAddressVo(rawEmail)
          : null,
      locale: (json['locale'] as String?) ?? 'es',
      timeZone: (json['time_zone'] as String?) ?? 'UTC',
      emailConfirmed: json.containsKey('email_confirmed')
          ? json['email_confirmed'] == true
          : true,
      initials: (rawInitials != null && rawInitials.isNotEmpty)
          ? ProfileInitialsVo(rawInitials)
          : ProfileInitialsVo.fromUsername(username.value),
      photoUrl: AbsoluteMediaUrlVo.tryParse(json['photo_url'] as String?),
    );
  }

  UserProfile copyWith({
    bool? emailConfirmed,
    ProfileInitialsVo? initials,
    AbsoluteMediaUrlVo? photoUrl,
    bool clearPhotoUrl = false,
  }) {
    return UserProfile(
      id: id,
      username: username,
      email: email,
      locale: locale,
      timeZone: timeZone,
      emailConfirmed: emailConfirmed ?? this.emailConfirmed,
      initials: initials ?? this.initials,
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
    );
  }
}
