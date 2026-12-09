// Branded UX master keys for avisos prefs (push / email / reminders).
// Traceability: [REQ-NOTIF-001]

enum NotificationMasterKey {
  push('push'),
  email('email'),
  reminders('reminders');

  final String apiValue;
  const NotificationMasterKey(this.apiValue);

  String get channel => switch (this) {
    NotificationMasterKey.push => 'push',
    NotificationMasterKey.email => 'email',
    NotificationMasterKey.reminders => 'in_app',
  };

  static NotificationMasterKey? tryParse(String raw) {
    final key = raw.trim().toLowerCase();
    for (final value in NotificationMasterKey.values) {
      if (value.apiValue == key) return value;
    }
    return null;
  }

  static const maxMastersInPayload = 3;
}
