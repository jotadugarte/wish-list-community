// API models for in-app inbox + preference channels (O1A/O7A).
// Traceability: [REQ-NOTIF-001]

import 'package:wish_list_mobile/features/notifications/notification_master_key.dart';

class InboxNotification {
  final int id;
  final String eventKey;
  final String title;
  final String? body;
  final Map<String, dynamic>? payload;
  final DateTime? readAt;
  final DateTime? createdAt;

  const InboxNotification({
    required this.id,
    required this.eventKey,
    required this.title,
    this.body,
    this.payload,
    this.readAt,
    this.createdAt,
  });

  bool get isUnread => readAt == null;

  factory InboxNotification.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int || id <= 0) {
      throw ArgumentError('Pre-condition failed: notification id must be > 0');
    }
    final eventKey = (json['event_key'] ?? '').toString();
    final title = (json['title'] ?? '').toString();
    if (eventKey.isEmpty || title.isEmpty) {
      throw ArgumentError('Pre-condition failed: event_key and title required');
    }
    return InboxNotification(
      id: id,
      eventKey: eventKey,
      title: title,
      body: json['body']?.toString(),
      payload: json['payload'] is Map
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : null,
      readAt: _parseTime(json['read_at']),
      createdAt: _parseTime(json['created_at']),
    );
  }

  static DateTime? _parseTime(Object? raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }
}

class NotificationPreferenceSnapshot {
  final Map<String, Map<String, bool>> channels;
  final List<String> defaultsEvents;
  final Map<String, bool>? masters;

  const NotificationPreferenceSnapshot({
    required this.channels,
    required this.defaultsEvents,
    this.masters,
  });

  factory NotificationPreferenceSnapshot.fromJson(Map<String, dynamic> json) {
    final rawChannels = json['channels'];
    final channels = <String, Map<String, bool>>{};
    if (rawChannels is Map) {
      rawChannels.forEach((eventKey, channelHash) {
        if (channelHash is! Map) return;
        channels[eventKey.toString()] = {
          for (final e in channelHash.entries)
            e.key.toString(): e.value == true,
        };
      });
    }
    final defaults = (json['defaults_events'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);
    Map<String, bool>? masters;
    final rawMasters = json['masters'];
    if (rawMasters is Map) {
      masters = {
        for (final e in rawMasters.entries.take(
          NotificationMasterKey.maxMastersInPayload,
        ))
          e.key.toString(): e.value == true,
      };
    }
    return NotificationPreferenceSnapshot(
      channels: channels,
      defaultsEvents: defaults,
      masters: masters,
    );
  }

  bool channelEnabled(String eventKey, String channel) {
    final stored = channels[eventKey]?[channel];
    if (stored != null) return stored;
    return true;
  }

  // [REQ-NOTIF-001] Prefer API masters snapshot; else recompute from channels.
  bool masterEnabled(NotificationMasterKey master) {
    final fromApi = masters?[master.apiValue];
    if (fromApi != null) return fromApi;

    final channel = master.channel;
    final events = defaultsEvents.isEmpty
        ? channels.keys.take(80)
        : defaultsEvents.take(80);
    if (events.isEmpty) return true;
    for (final eventKey in events) {
      if (!channelEnabled(eventKey, channel)) return false;
    }
    return true;
  }
}
