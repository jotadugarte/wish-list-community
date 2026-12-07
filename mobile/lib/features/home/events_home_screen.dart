import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/home/events_home_models.dart';
import 'package:wish_list_mobile/features/home/events_home_repository.dart';

// Dark events-home landing with Mon-first weekday strip (O3A/O5A–O15A).
// Traceability: [REQ-MOB-001], [REQ-WISH-007]
class EventsHomeScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final EventsHomeRepository repository;
  final ValueChanged<int>? onOpenWishlist;
  final VoidCallback? onCreateList;

  const EventsHomeScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.repository,
    this.onOpenWishlist,
    this.onCreateList,
  });

  @override
  State<EventsHomeScreen> createState() => _EventsHomeScreenState();
}

class _EventsHomeScreenState extends State<EventsHomeScreen> {
  late Future<EventsHomeFeedData> _future;
  String? _selectedDate;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.fetchFeed();
  }

  void _selectDate(String date) {
    setState(() {
      _selectedDate = date;
      _future = widget.repository.fetchFeed(date: date);
    });
  }

  Color _pastel(String key) {
    switch (key) {
      case 'rose':
        return DesignTokens.pastelRose;
      case 'lavender':
        return DesignTokens.pastelLavender;
      case 'mint':
        return DesignTokens.pastelMint;
      case 'cream':
      default:
        return DesignTokens.pastelCream;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final s = widget.strings;
    // Shell already provides Scaffold — use Material (not nested Scaffold).
    return Material(
      color: t.bg,
      child: FutureBuilder<EventsHomeFeedData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(child: Text(s.genericError, style: TextStyle(color: t.text)));
          }
          final feed = snapshot.data!;
          final selected = _selectedDate ?? feed.selectedDate;
          final labels = feed.weekdayStrip.labelsFor(s.locale);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                s.eventsHomeHeading,
                style: TextStyle(
                  color: t.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  fontFamily: t.headingFontFamily,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < feed.weekdayStrip.dates.length; i++)
                    ChoiceChip(
                      label: Text(labels[i]),
                      selected: feed.weekdayStrip.dates[i] == selected,
                      onSelected: (_) => _selectDate(feed.weekdayStrip.dates[i]),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (feed.empty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.eventsHomeEmpty, style: TextStyle(color: t.text)),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: widget.onCreateList,
                      child: Text(s.eventsHomeEmptyCta),
                    ),
                  ],
                )
              else ...[
                for (final card in feed.cards)
                  Material(
                    color: _pastel(card.pastelKey),
                    borderRadius: BorderRadius.circular(8),
                    child: ListTile(
                      title: Text(card.title),
                      subtitle: Text('${card.eventDate} · ${s.daysUntilLabel(card.daysUntil)}'),
                      trailing: Text(s.eventsHomeView),
                      onTap: () => widget.onOpenWishlist?.call(card.wishlistId),
                    ),
                  ),
                if (feed.truncated) ...[
                  const SizedBox(height: 12),
                  Text(s.eventsHomeTruncated, style: TextStyle(color: t.text)),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}
