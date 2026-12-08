import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/values/pastel_key.dart';
import 'package:wish_list_mobile/core/widgets/profile_avatar.dart';
import 'package:wish_list_mobile/features/auth/user_profile.dart';
import 'package:wish_list_mobile/features/home/events_home_models.dart';
import 'package:wish_list_mobile/features/home/events_home_repository.dart';

// Light AMANEE events-home landing with Ñata composition (O1/O3/O4).
// Traceability: [REQ-MOB-001], [REQ-WISH-007], [REQ-ARCH-001]
class EventsHomeScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final EventsHomeRepository repository;
  final ValueChanged<int>? onOpenWishlist;
  final VoidCallback? onCreateList;
  final UserProfile? currentUser;
  final VoidCallback? onOpenAccount;
  final ValueChanged<String>? onAccountMenuSelected;

  const EventsHomeScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.repository,
    this.onOpenWishlist,
    this.onCreateList,
    this.currentUser,
    this.onOpenAccount,
    this.onAccountMenuSelected,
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Material(
        color: t.bg,
        // Top inset is applied by the shell SafeArea when AppBar is omitted.
        child: FutureBuilder<EventsHomeFeedData>(
          future: _future,
          builder: (context, snapshot) => _buildFeed(snapshot),
        ),
      ),
    );
  }

  Widget _buildFeed(AsyncSnapshot<EventsHomeFeedData> snapshot) {
    final t = widget.tokens;
    final s = widget.strings;
    final loading = snapshot.connectionState != ConnectionState.done;
    final failed = !loading && (snapshot.hasError || snapshot.data == null);
    final feed = failed ? null : snapshot.data;
    final selected = feed == null ? null : (_selectedDate ?? feed.selectedDate.value);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _brandRow(s, t),
        const SizedBox(height: 12),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (failed || feed == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(child: Text(s.genericError, style: TextStyle(color: t.text))),
          )
        else ...[
          _weekdayStrip(feed, selected!, s, t),
          const SizedBox(height: 16),
          if (feed.empty) _emptyState(s, t) else ..._cardSection(feed, s, t),
        ],
      ],
    );
  }

  Widget _brandRow(AppStrings s, DesignTokens t) {
    final user = widget.currentUser;
    return Row(
      children: [
        Expanded(
          child: Text(
            t.appName,
            style: AppTheme.headingStyle(t, fontSize: 24).copyWith(color: t.primary),
          ),
        ),
        if (user != null) _accountAvatar(user, s, t),
      ],
    );
  }

  // Account menu lives in the brand row on home (no AppBar chrome).
  Widget _accountAvatar(UserProfile user, AppStrings s, DesignTokens t) {
    final avatar = ProfileAvatar(
      tokens: t,
      initials: user.initials.value,
      photoUrl: user.photoUrl?.value,
      size: 40,
      onTap: widget.onAccountMenuSelected == null ? widget.onOpenAccount : null,
    );
    final onMenu = widget.onAccountMenuSelected;
    if (onMenu == null) return avatar;
    return PopupMenuButton<String>(
      tooltip: s.navAccount,
      onSelected: onMenu,
      itemBuilder: (context) => [
        PopupMenuItem(value: 'search', child: Text(s.navSearch)),
        PopupMenuItem(value: 'shared', child: Text(s.navShared)),
        PopupMenuItem(value: 'reservations', child: Text(s.navReservations)),
        PopupMenuItem(value: 'notifications', child: Text(s.navNotifications)),
        PopupMenuItem(value: 'activities', child: Text(s.navActivities)),
        PopupMenuItem(value: 'profile', child: Text(s.navProfile)),
      ],
      child: avatar,
    );
  }

  Widget _weekdayStrip(
    EventsHomeFeedData feed,
    String selected,
    AppStrings s,
    DesignTokens t,
  ) {
    final labels = feed.weekdayStrip.labelsFor(s.locale);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < feed.weekdayStrip.dates.length; i++)
          InkWell(
            key: Key('weekday_chip_circle_$i'),
            onTap: () => _selectDate(feed.weekdayStrip.dates[i].value),
            customBorder: const CircleBorder(),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: feed.weekdayStrip.dates[i].value == selected
                    ? t.primary
                    : const Color(0xFFFFFFFF),
                border: Border.all(color: t.border),
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  color: feed.weekdayStrip.dates[i].value == selected
                      ? t.primaryFg
                      : t.primary,
                  fontWeight: feed.weekdayStrip.dates[i].value == selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ),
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
      Column(
        key: const Key('events_featured'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final card in feed.featuredCards) ...[
            _featuredCard(card, s, t),
            const SizedBox(height: 12),
          ],
        ],
      ),
      if (feed.upcomingCards.isNotEmpty) ...[
        Text(s.eventsHomeUpcoming, style: AppTheme.headingStyle(t, fontSize: 18)),
        const SizedBox(height: 8),
        SizedBox(
          key: const Key('events_proximos'),
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: feed.upcomingCards.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final card = feed.upcomingCards[index];
              return SizedBox(
                width: 180,
                child: _upcomingCard(card, s, t),
              );
            },
          ),
        ),
      ],
      if (feed.truncated) ...[
        const SizedBox(height: 12),
        Text(s.eventsHomeTruncated, style: TextStyle(color: t.text)),
      ],
    ];
  }

  Widget _featuredCard(EventCardData card, AppStrings s, DesignTokens t) {
    return Material(
      color: _pastel(card.pastelKey),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.card_giftcard_outlined, color: t.primary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.title,
                    style: AppTheme.headingStyle(t, fontSize: 18).copyWith(color: t.primary),
                  ),
                  Text(
                    '${card.eventDate.value} · ${s.daysUntilLabel(card.daysUntil)}',
                    style: TextStyle(color: t.primary),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => widget.onOpenWishlist?.call(card.wishlistId),
                    child: Text(s.eventsHomeView),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _upcomingCard(EventCardData card, AppStrings s, DesignTokens t) {
    return Material(
      color: _pastel(card.pastelKey),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              card.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.primary, fontWeight: FontWeight.w600),
            ),
            Text(card.eventDate.value, style: TextStyle(fontSize: 12, color: t.primary)),
            const Spacer(),
            TextButton(
              onPressed: () => widget.onOpenWishlist?.call(card.wishlistId),
              child: Text(s.eventsHomeView),
            ),
          ],
        ),
      ),
    );
  }
}
