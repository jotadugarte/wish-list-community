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
  final String initials;
  final String? photoUrl;

  const UserProfile({
    required this.id,
    required this.username,
    this.email,
    this.locale = 'es',
    this.timeZone = 'UTC',
    this.emailConfirmed = true,
    this.initials = '',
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
          ? rawInitials
          : _fallbackInitials(username.value),
      photoUrl: json['photo_url'] as String?,
    );
  }

  UserProfile copyWith({
    bool? emailConfirmed,
    String? initials,
    String? photoUrl,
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

  static String _fallbackInitials(String username) {
    final parts = username
        .split(RegExp(r'[^A-Za-z0-9]+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    final cleaned = username.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (cleaned.isEmpty) return '?';
    return cleaned[0].toUpperCase();
  }
}
