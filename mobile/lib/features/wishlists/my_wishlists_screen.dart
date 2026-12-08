import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/values/cr_date_format.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_detail_screen.dart';
import 'package:wish_list_mobile/features/items/item_repository.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_repository.dart';
import 'package:wish_list_mobile/features/reservations/reservation_repository.dart';
import 'package:wish_list_mobile/features/reservations/my_reservations_screen.dart';
import 'package:wish_list_mobile/features/gifts/gift_repository.dart';

// Lists the owner's wishlists and supports create with default friends privacy.
// Traceability: [REQ-WISH-001], [REQ-WISH-004], [REQ-WISH-007], [REQ-USER-002]
class MyWishlistsScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final WishlistRepository wishlistRepository;
  final ReservationRepository? reservationRepository;
  final GiftRepository? giftRepository;
  final DateTime? initialEventDateForTest;

  const MyWishlistsScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.wishlistRepository,
    this.reservationRepository,
    this.giftRepository,
    this.initialEventDateForTest,
  });

  @override
  State<MyWishlistsScreen> createState() => _MyWishlistsScreenState();
}

class _MyWishlistsScreenState extends State<MyWishlistsScreen> {
  List<WishlistShell> _wishlists = const [];
  String? _error;
  bool _loading = true;
  final _titleController = TextEditingController();
  DateTime? _eventDate;

  @override
  void initState() {
    super.initState();
    _eventDate = widget.initialEventDateForTest;
    _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.wishlistRepository.fetchMyWishlists();
      if (mounted) setState(() => _wishlists = list);
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickEventDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) {
      setState(() => _eventDate = picked);
    }
  }

  String? get _eventDateIso {
    final d = _eventDate;
    if (d == null) return null;
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${d.year}-$mm-$dd';
  }

  Future<void> _create() async {
    try {
      await widget.wishlistRepository.createWishlist(
        title: _titleController.text,
        eventDate: _eventDateIso,
      );
      _titleController.clear();
      setState(() => _eventDate = null);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(s.myWishlistsTitle, style: Theme.of(context).textTheme.titleLarge),
        ..._reservationsButton(s),
        const SizedBox(height: 12),
        ..._createForm(s),
        const SizedBox(height: 16),
        if (_wishlists.isEmpty) Text(s.noWishlistsYet),
        ..._wishlists.map(_wishlistTile),
      ],
    );
  }

  List<Widget> _reservationsButton(AppStrings s) {
    if (widget.reservationRepository == null) return const [];
    return [
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MyReservationsScreen(
                tokens: widget.tokens,
                strings: widget.strings,
                reservationRepository: widget.reservationRepository!,
                giftRepository: widget.giftRepository,
              ),
            ),
          );
        },
        child: Text(s.openMyReservationsAction),
      ),
    ];
  }

  List<Widget> _createForm(AppStrings s) {
    return [
      TextField(
        controller: _titleController,
        decoration: InputDecoration(labelText: s.wishlistTitleLabel),
      ),
      const SizedBox(key: Key('wishlist_form_field_gap'), height: 16),
      _eventDateField(s),
      const SizedBox(key: Key('wishlist_form_field_gap'), height: 16),
      FilledButton(onPressed: _create, child: Text(s.createWishlistButton)),
      if (_error != null) ...[
        const SizedBox(key: Key('wishlist_form_field_gap'), height: 16),
        Text(_error!, style: TextStyle(color: widget.tokens.accent)),
      ],
    ];
  }

  Widget _eventDateField(AppStrings s) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(s.eventDateLabel),
      subtitle: Text(
        _eventDate == null ? '—' : CrDateFormat.format(_eventDate!),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_eventDate != null)
            TextButton(
              onPressed: () => setState(() => _eventDate = null),
              child: Text(s.clearEventDateLabel),
            ),
          IconButton(
            onPressed: _pickEventDate,
            icon: const Icon(Icons.calendar_today),
          ),
        ],
      ),
    );
  }

  Widget _wishlistTile(WishlistShell w) {
    final s = widget.strings;
    return ListTile(
      title: Text(w.title),
      subtitle: Text(
        [
          w.isShared ? s.privacySharedLabel : s.privacyFriendsLabel,
          if (w.eventDate != null && w.eventDate!.isNotEmpty)
            CrDateFormat.formatIso(w.eventDate!) ?? w.eventDate!,
        ].join(' · '),
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => WishlistDetailScreen(
              reservationRepository: widget.reservationRepository,
              giftRepository: widget.giftRepository,
              tokens: widget.tokens,
              strings: s,
              wishlistRepository: widget.wishlistRepository,
              itemRepository: ItemRepository(apiClient: widget.wishlistRepository.apiClient),
              wishlistId: w.id,
              canManage: true,
            ),
          ),
        );
      },
    );
  }
}
