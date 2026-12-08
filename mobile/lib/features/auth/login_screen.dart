import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wish_list_mobile/core/config/public_host_config.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/app_icon_badge.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/auth/account_restore_screen.dart';
import 'package:wish_list_mobile/features/auth/password_field.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/password_reset_screen.dart';
import 'package:wish_list_mobile/features/auth/sign_up_screen.dart';

// Login screen powered by DesignTokens, AppStrings, and AuthRepository.
// Traceability: [REQ-AUTH-001], [REQ-AUTH-003], [REQ-AUTH-005], [REQ-LIFE-002], [REQ-USER-002]
class LoginScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final AuthRepository authRepository;
  final ValueChanged<UserProfile> onAuthenticated;
  final Future<String?> Function()? resolveFcmToken;
  final Future<void> Function(Uri uri)? onOpenLegalUri;
  final VoidCallback? onPressFeedback;

  const LoginScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.authRepository,
    required this.onAuthenticated,
    this.resolveFcmToken,
    this.onOpenLegalUri,
    this.onPressFeedback,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // [REQ-AUTH-005] Visual + haptic press feedback on locked auth controls.
  void _pressFeedback() {
    final custom = widget.onPressFeedback;
    if (custom != null) {
      custom();
      return;
    }
    HapticFeedback.lightImpact();
  }

  // [REQ-AUTH-005] Opens Terms/Privacy externally (injectable opener or launchUrl).
  Future<void> _openLegal(Uri uri) async {
    final opener = widget.onOpenLegalUri;
    if (opener != null) {
      await opener(uri);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // [REQ-AUTH-001] Validates credentials via EmailAddressVo and submits login.
  Future<void> _submitLogin() async {
    _pressFeedback();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final fcmToken = await widget.resolveFcmToken?.call();
      final profile = await widget.authRepository.login(
        rawEmail: _emailController.text,
        password: _passwordController.text,
        fcmToken: fcmToken,
      );
      if (mounted) {
        widget.onAuthenticated(profile);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = widget.strings.errorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // [REQ-AUTH-002] [REQ-AUTH-005] Opens registration with quiet signup CTA feedback.
  void _openSignUp() {
    _pressFeedback();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SignUpScreen(
          tokens: widget.tokens,
          strings: widget.strings,
          authRepository: widget.authRepository,
          resolveFcmToken: widget.resolveFcmToken,
          onOpenLegalUri: widget.onOpenLegalUri,
          onPressFeedback: widget.onPressFeedback,
          onRegistered: (profile) {
            Navigator.of(context).pop();
            widget.onAuthenticated(profile);
          },
        ),
      ),
    );
  }

  // [REQ-AUTH-003] Opens the anti-enumeration password reset screen.
  void _openPasswordReset() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PasswordResetScreen(
          tokens: widget.tokens,
          strings: widget.strings,
          authRepository: widget.authRepository,
        ),
      ),
    );
  }

  // [REQ-LIFE-002] Opens the 30-day account restore screen.
  void _openAccountRestore() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountRestoreScreen(
          tokens: widget.tokens,
          strings: widget.strings,
          authRepository: widget.authRepository,
          onRestored: widget.onAuthenticated,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    return Scaffold(
      appBar: AppBar(title: Text(t.appName)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(t),
                  const SizedBox(height: 16),
                  ..._buildFormFields(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(DesignTokens t) {
    return Row(
      children: [
        AppIconBadge(icon: Icons.card_giftcard_outlined, tokens: t),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            widget.strings.signInTitle,
            style: AppTheme.headingStyle(t),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildFormFields() {
    final s = widget.strings;
    return [
      TextField(
        key: const Key('login_email_field'),
        controller: _emailController,
        decoration: InputDecoration(
          labelText: s.emailLabel,
          filled: true,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      PasswordField(
        fieldKey: const Key('login_password_field'),
        toggleKey: const Key('login_password_visibility_toggle'),
        controller: _passwordController,
        labelText: s.passwordLabel,
        showTooltip: s.showPasswordLabel,
        hideTooltip: s.hidePasswordLabel,
      ),
      if (_errorMessage != null) ...[
        const SizedBox(height: 12),
        Text(_errorMessage!, style: const TextStyle(color: Color(0xFFD9383A))),
      ],
      const SizedBox(height: 20),
      ElevatedButton(
        key: const Key('login_submit_button'),
        onPressed: _isLoading ? null : _submitLogin,
        child: Text(_isLoading ? s.signingInButton : s.signInButton),
      ),
      TextButton(
        key: const Key('signup_link'),
        onPressed: _openSignUp,
        child: Text(s.signUpLink),
      ),
      ..._legalLinks(s),
      TextButton(
        key: const Key('forgot_password_link'),
        onPressed: _openPasswordReset,
        child: Text(s.forgotPasswordLink),
      ),
      TextButton(
        key: const Key('restore_account_link'),
        onPressed: _openAccountRestore,
        child: Text(s.restoreAccountLink),
      ),
    ];
  }

  // [REQ-AUTH-005] Terms/Privacy entry points for the login card.
  List<Widget> _legalLinks(AppStrings s) {
    return [
      TextButton(
        key: const Key('login_legal_terms_link'),
        onPressed: () => _openLegal(PublicHostConfig.termsUri(locale: s.locale)),
        child: Text(s.termsLinkLabel),
      ),
      TextButton(
        key: const Key('login_legal_privacy_link'),
        onPressed: () =>
            _openLegal(PublicHostConfig.privacyUri(locale: s.locale)),
        child: Text(s.privacyLinkLabel),
      ),
    ];
  }
}
