import 'package:wish_list_mobile/core/values/iso_date_vo.dart';
import 'package:wish_list_mobile/core/values/pastel_key.dart';

// Events-home feed models mirrored from /api/v1/events_home.
// Traceability: [REQ-WISH-007] O5A–O15A
class EventCardData {
  final int wishlistId;
  final String title;
  final IsoDateVo eventDate;
  final int daysUntil;
  final PastelKey pastelKey;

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
    final eventDate = IsoDateVo((json['event_date'] ?? '').toString());
    final pastelKey = PastelKey.parse(json['pastel_key']?.toString());
    final card = EventCardData(
      wishlistId: id,
      title: title,
      eventDate: eventDate,
      daysUntil: (json['days_until'] as num?)?.toInt() ?? 0,
      pastelKey: pastelKey,
    );
    if (card.eventDate.value.isEmpty) {
      throw StateError('Post-condition failed: blank event date');
    }
    return card;
  }
}

class WeekdayStripData {
  final List<IsoDateVo> dates;
  final List<String> labelsEs;
  final List<String> labelsEn;

  const WeekdayStripData({
    required this.dates,
    required this.labelsEs,
    required this.labelsEn,
  });

  factory WeekdayStripData.fromJson(Map<String, dynamic> json) {
    final dates = (json['dates'] as List? ?? const [])
        .map((e) => IsoDateVo(e.toString()))
        .toList();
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
  static const int maxCards = PastelKey.maxCards;

  final IsoDateVo selectedDate;
  final bool empty;
  final bool truncated;
  final WeekdayStripData weekdayStrip;
  final List<EventCardData> cards;
  final List<EventCardData> featuredCards;
  final List<EventCardData> upcomingCards;

  const EventsHomeFeedData({
    required this.selectedDate,
    required this.empty,
    required this.truncated,
    required this.weekdayStrip,
    required this.cards,
    required this.featuredCards,
    required this.upcomingCards,
  });

  factory EventsHomeFeedData.fromJson(Map<String, dynamic> json) {
    final strip = WeekdayStripData.fromJson(
      Map<String, dynamic>.from(json['weekday_strip'] as Map? ?? const {}),
    );
    final cards = (json['cards'] as List? ?? const [])
        .map((e) => EventCardData.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (cards.length > maxCards) {
      throw StateError('Post-condition failed: too many cards');
    }
    final selectedDate = IsoDateVo((json['selected_date'] ?? '').toString());
    List<EventCardData> parseList(String key, {required int max}) {
      final raw = json[key] as List?;
      if (raw == null) return const <EventCardData>[];
      if (raw.length > max) {
        throw StateError('Post-condition failed: too many $key');
      }
      return raw
          .map((e) => EventCardData.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    // Featured home cards are the first two; upcoming shares the cards ceiling.
    final featured = parseList('featured_cards', max: 2);
    final upcoming = parseList('upcoming_cards', max: maxCards);
    final resolvedFeatured = featured.isNotEmpty ? featured : cards.take(2).toList();
    final resolvedUpcoming =
        upcoming.isNotEmpty ? upcoming : cards.skip(2).toList();

    return EventsHomeFeedData(
      selectedDate: selectedDate,
      empty: json['empty'] == true || cards.isEmpty,
      truncated: json['truncated'] == true,
      weekdayStrip: strip,
      cards: cards,
      featuredCards: resolvedFeatured,
      upcomingCards: resolvedUpcoming,
    );
  }
}
