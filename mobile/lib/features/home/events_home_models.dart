// Events-home feed models mirrored from /api/v1/events_home.
// Traceability: [REQ-WISH-007] O5A–O15A
class EventCardData {
  final int wishlistId;
  final String title;
  final String eventDate;
  final int daysUntil;
  final String pastelKey;

  const EventCardData({
    required this.wishlistId,
    required this.title,
    required this.eventDate,
    required this.daysUntil,
    required this.pastelKey,
  });

  factory EventCardData.fromJson(Map<String, dynamic> json) {
    final id = json['wishlist_id'];
    if (id is! int || id <= 0) {
      throw ArgumentError('Pre-condition failed: wishlist_id required');
    }
    final title = (json['title'] ?? '').toString().trim();
    if (title.isEmpty) {
      throw ArgumentError('Pre-condition failed: title blank');
    }
    return EventCardData(
      wishlistId: id,
      title: title,
      eventDate: (json['event_date'] ?? '').toString(),
      daysUntil: (json['days_until'] as num?)?.toInt() ?? 0,
      pastelKey: (json['pastel_key'] ?? 'cream').toString(),
    );
  }
}

class WeekdayStripData {
  final List<String> dates;
  final List<String> labelsEs;
  final List<String> labelsEn;

  const WeekdayStripData({
    required this.dates,
    required this.labelsEs,
    required this.labelsEn,
  });

  factory WeekdayStripData.fromJson(Map<String, dynamic> json) {
    final dates = (json['dates'] as List? ?? const []).map((e) => e.toString()).toList();
    final labelsEs = (json['labels_es'] as List? ?? const []).map((e) => e.toString()).toList();
    final labelsEn = (json['labels_en'] as List? ?? const []).map((e) => e.toString()).toList();
    if (dates.length != 7) {
      throw StateError('Post-condition failed: strip must have 7 days');
    }
    if (labelsEs.length != 7 || labelsEn.length != 7) {
      throw StateError('Post-condition failed: weekday labels must have 7 entries');
    }
    return WeekdayStripData(
      dates: dates,
      labelsEs: labelsEs,
      labelsEn: labelsEn,
    );
  }

  List<String> labelsFor(String locale) =>
      locale.startsWith('en') ? labelsEn : labelsEs;
}

class EventsHomeFeedData {
  final String selectedDate;
  final bool empty;
  final bool truncated;
  final WeekdayStripData weekdayStrip;
  final List<EventCardData> cards;

  const EventsHomeFeedData({
    required this.selectedDate,
    required this.empty,
    required this.truncated,
    required this.weekdayStrip,
    required this.cards,
  });

  factory EventsHomeFeedData.fromJson(Map<String, dynamic> json) {
    final strip = WeekdayStripData.fromJson(
      Map<String, dynamic>.from(json['weekday_strip'] as Map? ?? const {}),
    );
    final cards = (json['cards'] as List? ?? const [])
        .map((e) => EventCardData.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return EventsHomeFeedData(
      selectedDate: (json['selected_date'] ?? '').toString(),
      empty: json['empty'] == true || cards.isEmpty,
      truncated: json['truncated'] == true,
      weekdayStrip: strip,
      cards: cards,
    );
  }
}
