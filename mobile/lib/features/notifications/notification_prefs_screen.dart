import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/notifications/notification_master_key.dart';
import 'package:wish_list_mobile/features/notifications/notification_repository.dart';

// Three master avisos toggles (phone / email / reminders). Traceability: [REQ-NOTIF-001]
class NotificationPrefsScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final NotificationRepository notificationRepository;

  const NotificationPrefsScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.notificationRepository,
  });

  @override
  State<NotificationPrefsScreen> createState() =>
      _NotificationPrefsScreenState();
}

class _NotificationPrefsScreenState extends State<NotificationPrefsScreen> {
  NotificationPreferenceSnapshot? _prefs;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await widget.notificationRepository.fetchPreferences();
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = widget.strings.errorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _toggleMaster(NotificationMasterKey master, bool value) async {
    try {
      final updated = await widget.notificationRepository.updateMaster(
        master: master,
        enabled: value,
      );
      if (!mounted) return;
      setState(() => _prefs = updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.strings.errorMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null || _prefs == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.strings.notificationPrefsTitle)),
        body: Center(child: Text(_error ?? widget.strings.genericError)),
      );
    }
    final prefs = _prefs!;
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.notificationPrefsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            key: const Key('pref_master_push'),
            title: Text(s.pushChannelLabel),
            subtitle: Text(s.notificationMasterPushHelp),
            value: prefs.masterEnabled(NotificationMasterKey.push),
            onChanged: (v) => _toggleMaster(NotificationMasterKey.push, v),
          ),
          SwitchListTile(
            key: const Key('pref_master_email'),
            title: Text(s.emailChannelLabel),
            subtitle: Text(s.notificationMasterEmailHelp),
            value: prefs.masterEnabled(NotificationMasterKey.email),
            onChanged: (v) => _toggleMaster(NotificationMasterKey.email, v),
          ),
          SwitchListTile(
            key: const Key('pref_master_reminders'),
            title: Text(s.notificationRemindersLabel),
            subtitle: Text(s.notificationMasterRemindersHelp),
            value: prefs.masterEnabled(NotificationMasterKey.reminders),
            onChanged: (v) =>
                _toggleMaster(NotificationMasterKey.reminders, v),
          ),
        ],
      ),
    );
  }
}
