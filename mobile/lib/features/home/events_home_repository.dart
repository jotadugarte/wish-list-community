import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/features/home/events_home_models.dart';

// Loads the events-home feed for Flutter parity with Hotwire.
// Traceability: [REQ-ARCH-001], [REQ-WISH-007]
class EventsHomeRepository {
  final ApiClient apiClient;

  const EventsHomeRepository({required this.apiClient});

  // [REQ-WISH-007] Fetches cards + weekday strip for an optional ISO date.
  Future<EventsHomeFeedData> fetchFeed({String? date}) async {
    final response = await apiClient.request(
      method: 'GET',
      path: '/api/v1/events_home',
      queryParams: date == null || date.isEmpty ? null : {'date': date},
    );
    final feed = EventsHomeFeedData.fromJson(response.body);
    if (feed.weekdayStrip.dates.length != 7) {
      throw StateError('Post-condition failed: weekday strip incomplete');
    }
    return feed;
  }
}
