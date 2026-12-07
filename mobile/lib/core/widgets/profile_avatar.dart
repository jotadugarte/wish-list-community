import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';

// Circular avatar: network photo when present, otherwise ProfileInitials fallback (O5A).
// Traceability: [REQ-USER-005] [REQ-MOB-001]
class ProfileAvatar extends StatelessWidget {
  final DesignTokens tokens;
  final String initials;
  final String? photoUrl;
  final double size;
  final VoidCallback? onTap;

  const ProfileAvatar({
    super.key,
    required this.tokens,
    required this.initials,
    this.photoUrl,
    this.size = 40,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: _content(),
      ),
    );
    if (onTap == null) return child;
    return InkWell(
      key: const Key('profile_avatar_tap'),
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: child,
    );
  }

  Widget _content() {
    final url = photoUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _initialsBadge(),
      );
    }
    return _initialsBadge();
  }

  Widget _initialsBadge() {
    return ColoredBox(
      color: DesignTokens.pastelMint,
      child: Center(
        child: Text(
          initials,
          key: const Key('profile_avatar_initials'),
          style: TextStyle(
            color: tokens.primary,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.35,
          ),
        ),
      ),
    );
  }
}
