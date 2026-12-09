import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wish_list_mobile/core/config/public_host_config.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/widgets/profile_avatar.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/notifications/inbox_screen.dart';
import 'package:wish_list_mobile/features/notifications/notification_prefs_screen.dart';
import 'package:wish_list_mobile/features/notifications/notification_repository.dart';

// Profile screen with avatar photo upload (FC1), logout, and soft-delete.
// Traceability: [REQ-USER-001], [REQ-USER-005], [REQ-AUTH-001], [REQ-LIFE-002]
class ProfileSettingsScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final UserProfile user;
  final AuthRepository authRepository;
  final Future<void> Function() onSignedOut;
  final NotificationRepository? notificationRepository;
  final void Function(Uri uri)? onOpenLegalUri;
  final ValueChanged<UserProfile>? onProfileUpdated;

  const ProfileSettingsScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.user,
    required this.authRepository,
    required this.onSignedOut,
    this.notificationRepository,
    this.onOpenLegalUri,
    this.onProfileUpdated,
  });

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late UserProfile _user;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      await widget.onSignedOut();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(widget.strings.errorMessage(e))),
      );
    }
  }

  Future<void> _uploadPhoto() async {
    if (_busy) return;
    final picker = ImagePicker();
    XFile? file;
    try {
      file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.strings.profilePhotoErrorMessage(e))),
      );
      return;
    }
    if (file == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await file.readAsBytes();
      final updated = await widget.authRepository.uploadProfilePhoto(
        bytes: bytes,
        filename: file.name,
      );
      if (!mounted) return;
      setState(() => _user = updated);
      widget.onProfileUpdated?.call(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.strings.profilePhotoErrorMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removePhoto() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.authRepository.deleteProfilePhoto();
      final refreshed = await widget.authRepository.fetchCurrentProfile();
      if (!mounted) return;
      setState(() => _user = refreshed);
      widget.onProfileUpdated?.call(refreshed);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.strings.profilePhotoErrorMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _identityCard(),
        const SizedBox(height: 16),
        ..._notificationTiles(context),
        ..._legalTiles(),
        const SizedBox(height: 16),
        ..._sessionActions(context),
      ],
    );
  }

  Widget _identityCard() {
    final s = widget.strings;
    final t = widget.tokens;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ProfileAvatar(
                  tokens: t,
                  initials: _user.initials.value,
                  photoUrl: _user.photoUrl?.value,
                  size: 56,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('@${_user.username.value}'),
                      Text(
                        '${s.languageLabel}: ${_user.locale} • '
                        '${s.timeZoneLabel}: ${_user.timeZone}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(s.photoHeading),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(
                  key: const Key('profile_photo_upload'),
                  onPressed: _busy ? null : _uploadPhoto,
                  child: Text(s.photoUploadLabel),
                ),
                if (_user.photoUrl != null && _user.photoUrl!.value.isNotEmpty)
                  OutlinedButton(
                    key: const Key('profile_photo_remove'),
                    onPressed: _busy ? null : _removePhoto,
                    child: Text(s.photoRemoveLabel),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _notificationTiles(BuildContext context) {
    final repo = widget.notificationRepository;
    if (repo == null) return const [];
    final s = widget.strings;
    return [
      ListTile(
        key: const Key('open_inbox'),
        leading: const Icon(Icons.notifications_outlined),
        title: Text(s.inboxTitle),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: Text(s.inboxTitle)),
                body: InboxScreen(
                  tokens: widget.tokens,
                  strings: s,
                  notificationRepository: repo,
                ),
              ),
            ),
          );
        },
      ),
      ListTile(
        key: const Key('open_notification_prefs'),
        leading: const Icon(Icons.tune),
        title: Text(s.notificationPrefsTitle),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NotificationPrefsScreen(
                tokens: widget.tokens,
                strings: s,
                notificationRepository: repo,
              ),
            ),
          );
        },
      ),
    ];
  }

  List<Widget> _legalTiles() {
    final s = widget.strings;
    return [
      ListTile(
        key: const Key('legal_terms_link'),
        leading: const Icon(Icons.description_outlined),
        title: Text(s.termsLinkLabel),
        subtitle: Text(PublicHostConfig.termsUri(locale: s.locale).toString()),
        onTap: () => widget.onOpenLegalUri?.call(
          PublicHostConfig.termsUri(locale: s.locale),
        ),
      ),
      ListTile(
        key: const Key('legal_privacy_link'),
        leading: const Icon(Icons.privacy_tip_outlined),
        title: Text(s.privacyLinkLabel),
        subtitle: Text(
          PublicHostConfig.privacyUri(locale: s.locale).toString(),
        ),
        onTap: () => widget.onOpenLegalUri?.call(
          PublicHostConfig.privacyUri(locale: s.locale),
        ),
      ),
    ];
  }

  List<Widget> _sessionActions(BuildContext context) {
    final s = widget.strings;
    return [
      ElevatedButton(
        key: const Key('logout_button'),
        onPressed: () => _run(widget.authRepository.logout),
        child: Text(s.signOutButton),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        key: const Key('soft_delete_account_button'),
        onPressed: () => _run(widget.authRepository.softDeleteAccount),
        child: Text(s.softDeleteAccountButton),
      ),
    ];
  }
}
