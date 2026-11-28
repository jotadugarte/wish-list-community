import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/gifts/gift_models.dart';
import 'package:wish_list_mobile/features/gifts/gift_repository.dart';
import 'package:wish_list_mobile/features/reservations/reservation_models.dart';
import 'package:wish_list_mobile/features/reservations/reservation_repository.dart';

// My Reservations + open gifts dashboard (Sprint 5/6).
// Traceability: [REQ-RES-004], [REQ-GIFT-001], [REQ-COGIFT-002], [REQ-COGIFT-004]
class MyReservationsScreen extends StatefulWidget {
  final DesignTokens tokens;
  final AppStrings strings;
  final ReservationRepository reservationRepository;
  final GiftRepository? giftRepository;

  const MyReservationsScreen({
    super.key,
    required this.tokens,
    required this.strings,
    required this.reservationRepository,
    this.giftRepository,
  });

  @override
  State<MyReservationsScreen> createState() => _MyReservationsScreenState();
}

class _MyReservationsScreenState extends State<MyReservationsScreen> {
  List<ReservationModel> _rows = const [];
  List<GiftModel> _gifts = const [];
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
      final bundle =
          await widget.reservationRepository.fetchMineWithOpenGifts();
      if (mounted) {
        setState(() {
          _rows = bundle.reservations;
          _gifts = bundle.openGifts;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel(ReservationModel row) async {
    try {
      await widget.reservationRepository.cancel(reservationId: row.id);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  Future<void> _markPurchased(ReservationModel row) async {
    final gifts = widget.giftRepository;
    if (gifts == null) return;
    try {
      await gifts.markPurchased(reservationId: row.id);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  Future<void> _startSharedGift(ReservationModel row) async {
    try {
      await widget.reservationRepository.createGroupCoGift(reservationId: row.id);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  Future<void> _leaveSharedGift(ReservationModel row) async {
    final pool = row.groupCoGift;
    if (pool == null) return;
    try {
      await widget.reservationRepository.leaveGroupCoGift(groupCoGiftId: pool.id);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  String _sharedGiftLabel(ReservationModel row) {
    final pool = row.groupCoGift;
    if (pool == null) return '';
    final names = pool.memberships
        .map((m) => m.username == null ? '#${m.userId}' : '@${m.username}')
        .join(', ');
    // Placeholder product copy until Trello name lands (never hard-code Cooperacha).
    final label = widget.strings.locale == 'en'
        ? 'Shared gift (temp)'
        : 'Regalo compartido (temp)';
    return names.isEmpty ? label : '$label · $names';
  }

  Future<void> _markDelivered(GiftModel gift) async {
    final gifts = widget.giftRepository;
    if (gifts == null) return;
    try {
      await gifts.markDelivered(giftId: gift.id);
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = widget.strings.errorMessage(e));
    }
  }

  List<Widget> _reservationActions(ReservationModel row, AppStrings s) {
    final actions = <Widget>[];
    final canStartShared = row.isReserver &&
        row.groupCoGift == null &&
        (row.status == 'active' || row.status == 'expired_grace') &&
        row.activityId == null;
    if (canStartShared) {
      actions.add(
        TextButton(
          onPressed: () => _startSharedGift(row),
          child: Text(
            widget.strings.locale == 'en'
                ? 'Start shared gift'
                : 'Iniciar regalo compartido',
          ),
        ),
      );
    }
    if (!row.isReserver && row.groupCoGift != null) {
      actions.add(
        TextButton(
          onPressed: () => _leaveSharedGift(row),
          child: Text(
            widget.strings.locale == 'en'
                ? 'Leave shared gift'
                : 'Salir del regalo compartido',
          ),
        ),
      );
    }
    if (row.isReserver) {
      actions.add(
        TextButton(
          onPressed: () => _markPurchased(row),
          child: Text(s.markPurchasedButton),
        ),
      );
      actions.add(
        TextButton(
          onPressed: () => _cancel(row),
          child: Text(s.cancelReservationButton),
        ),
      );
    }
    return actions;
  }

  Widget _reservationTile(ReservationModel row, AppStrings s) {
    return ListTile(
      title: Text(row.itemTitle ?? '#${row.itemId}'),
      subtitle: Text(
        [
          '${row.wishlistTitle ?? ''} · ${row.status} · ${row.estimatedDate}',
          if (row.groupCoGift != null) _sharedGiftLabel(row),
        ].join('\n'),
      ),
      isThreeLine: row.groupCoGift != null,
      trailing: Wrap(spacing: 4, children: _reservationActions(row, s)),
    );
  }

  Widget _giftTile(GiftModel gift, AppStrings s) {
    return ListTile(
      title: Text(gift.itemTitle ?? '#${gift.itemId}'),
      subtitle: Text('${gift.wishlistTitle ?? ''} · ${gift.status}'),
      trailing: gift.status == 'purchased_secret'
          ? TextButton(
              onPressed: () => _markDelivered(gift),
              child: Text(s.markDeliveredButton),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.myReservationsTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Text(_error!, style: TextStyle(color: widget.tokens.accent)),
                  if (_rows.isEmpty && _gifts.isEmpty) Text(s.noReservationsYet),
                  for (final row in _rows) _reservationTile(row, s),
                  for (final gift in _gifts) _giftTile(gift, s),
                ],
              ),
            ),
    );
  }
}
