import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/values/pastel_key.dart';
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

  Color _pastel(PastelKey key) {
    switch (key) {
      case PastelKey.rose:
        return DesignTokens.pastelRose;
      case PastelKey.lavender:
        return DesignTokens.pastelLavender;
      case PastelKey.mint:
        return DesignTokens.pastelMint;
      case PastelKey.cream:
        return DesignTokens.pastelCream;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    return Material(
      color: t.bg,
      child: FutureBuilder<EventsHomeFeedData>(
        future: _future,
        builder: (context, snapshot) => _buildFeed(snapshot),
      ),
    );
  }

  Widget _buildFeed(AsyncSnapshot<EventsHomeFeedData> snapshot) {
    final t = widget.tokens;
    final s = widget.strings;
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError || snapshot.data == null) {
      return Center(child: Text(s.genericError, style: TextStyle(color: t.text)));
    }
    final feed = snapshot.data!;
    final selected = _selectedDate ?? feed.selectedDate.value;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _heading(s, t),
        const SizedBox(height: 12),
        _weekdayStrip(feed, selected, s),
        const SizedBox(height: 16),
        if (feed.empty) _emptyState(s, t) else ..._cardSection(feed, s, t),
      ],
    );
  }

  Widget _heading(AppStrings s, DesignTokens t) {
    return Text(
      s.eventsHomeHeading,
      style: TextStyle(
        color: t.text,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        fontFamily: t.headingFontFamily,
      ),
    );
  }

  Widget _weekdayStrip(EventsHomeFeedData feed, String selected, AppStrings s) {
    final labels = feed.weekdayStrip.labelsFor(s.locale);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < feed.weekdayStrip.dates.length; i++)
          ChoiceChip(
            label: Text(labels[i]),
            selected: feed.weekdayStrip.dates[i].value == selected,
            onSelected: (_) => _selectDate(feed.weekdayStrip.dates[i].value),
          ),
      ],
    );
  }

  Widget _emptyState(AppStrings s, DesignTokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.eventsHomeEmpty, style: TextStyle(color: t.text)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: widget.onCreateList,
          child: Text(s.eventsHomeEmptyCta),
        ),
      ],
    );
  }

  List<Widget> _cardSection(EventsHomeFeedData feed, AppStrings s, DesignTokens t) {
    return [
      for (final card in feed.cards) _eventCard(card, s),
      if (feed.truncated) ...[
        const SizedBox(height: 12),
        Text(s.eventsHomeTruncated, style: TextStyle(color: t.text)),
      ],
    ];
  }

  Widget _eventCard(EventCardData card, AppStrings s) {
    return Material(
      color: _pastel(card.pastelKey),
      borderRadius: BorderRadius.circular(8),
      child: ListTile(
        title: Text(card.title),
        subtitle: Text('${card.eventDate.value} · ${s.daysUntilLabel(card.daysUntil)}'),
        trailing: Text(s.eventsHomeView),
        onTap: () => widget.onOpenWishlist?.call(card.wishlistId),
      ),
    );
  }
}
