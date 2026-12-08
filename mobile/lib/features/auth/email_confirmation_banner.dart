import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';

// Discrete confirm/resend affordance for unconfirmed sessions (O5A / O6B).
// Traceability: [REQ-AUTH-004], [REQ-MOB-001]
class EmailConfirmationBanner extends StatelessWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final bool emailConfirmed;
  final Future<void> Function() onResend;

  const EmailConfirmationBanner({
    super.key,
    required this.tokens,
    required this.strings,
    required this.emailConfirmed,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    if (emailConfirmed) return const SizedBox.shrink();

    return Container(
      key: const Key('email_confirmation_banner_discrete'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              strings.emailConfirmBanner,
              style: TextStyle(color: tokens.primary, fontSize: 13),
            ),
          ),
          TextButton(
            key: const Key('email_confirmation_resend_button'),
            onPressed: () => onResend(),
            style: TextButton.styleFrom(
              foregroundColor: tokens.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(strings.emailConfirmResendButton),
          ),
        ],
      ),
    );
  }
}

// Explains why social entry points stay closed until email is confirmed (O2A).
// Traceability: [REQ-AUTH-004], [REQ-MOB-001]
class EmailConfirmationSocialLock extends StatelessWidget {
  final DesignTokens tokens;
  final AppStrings strings;

  const EmailConfirmationSocialLock({
    super.key,
    required this.tokens,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        key: const Key('email_confirmation_social_lock'),
        padding: const EdgeInsets.all(24),
        child: Text(
          strings.emailConfirmSocialLock,
          textAlign: TextAlign.center,
          style: TextStyle(color: tokens.primary),
        ),
      ),
    );
  }
}
