import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/api_config.dart';
import 'package:wish_list_mobile/core/network/secure_token_storage.dart';
import 'package:wish_list_mobile/core/theme/app_navigation_shell.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/values/domain_values.dart';
import 'package:wish_list_mobile/core/values/share_payload.dart';
import 'package:wish_list_mobile/features/auth/auth_repository.dart';
import 'package:wish_list_mobile/features/auth/email_confirmation_banner.dart';
import 'package:wish_list_mobile/features/auth/login_screen.dart';
import 'package:wish_list_mobile/features/auth/profile_settings_screen.dart';
import 'package:wish_list_mobile/features/items/item_form_screen.dart';
import 'package:wish_list_mobile/features/items/item_repository.dart';
import 'package:wish_list_mobile/features/notifications/notification_repository.dart';
import 'package:wish_list_mobile/features/notifications/push_registration.dart';
import 'package:wish_list_mobile/features/share/deep_link_router.dart';
import 'package:wish_list_mobile/features/share/inbound_link_bootstrap.dart';
import 'package:wish_list_mobile/features/share/last_wishlist_memory.dart';
import 'package:wish_list_mobile/features/share/share_intent_coordinator.dart';
import 'package:wish_list_mobile/features/share/share_intent_source.dart';
import 'package:wish_list_mobile/features/social/friends_list_screen.dart';
import 'package:wish_list_mobile/features/social/social_repository.dart';
import 'package:wish_list_mobile/features/social/user_search_screen.dart';
import 'package:wish_list_mobile/features/wishlists/friend_wishlists_screen.dart';
import 'package:wish_list_mobile/features/wishlists/my_wishlists_screen.dart';
import 'package:wish_list_mobile/features/wishlists/shared_wishlists_screen.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_detail_screen.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_repository.dart';
import 'package:wish_list_mobile/features/gifts/gift_repository.dart';
import 'package:wish_list_mobile/features/reservations/reservation_repository.dart';
import 'package:wish_list_mobile/features/activities/activity_repository.dart';
import 'package:wish_list_mobile/features/activities/activities_list_screen.dart';
import 'package:wish_list_mobile/features/home/events_home_repository.dart';
import 'package:wish_list_mobile/features/home/events_home_screen.dart';
import 'package:wish_list_mobile/features/notifications/inbox_screen.dart';
import 'package:wish_list_mobile/features/reservations/my_reservations_screen.dart';

// Entry point for Wish List Community mobile app (iOS & Android).
// Run with: flutter run --dart-define=API_BASE_URL=https://your-server
// Traceability: [REQ-ARCH-001], [REQ-AUTH-001], [REQ-SOC-001], [REQ-WISH-001], [REQ-USER-002], [REQ-MOB-001]
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = SecureTokenStorage(store: FlutterKeyValueStore());
  final apiClient = ApiClient(
    baseUrl: resolveApiBaseUrl(
      override: const String.fromEnvironment('API_BASE_URL'),
      platform: defaultTargetPlatform,
      isRelease: kReleaseMode,
    ),
    tokenStorage: tokenStorage,
  );
  final authRepo = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  final socialRepo = SocialRepository(apiClient: apiClient);
  final wishlistRepo = WishlistRepository(apiClient: apiClient);
  final activityRepo = ActivityRepository(apiClient: apiClient);
  final reservationRepo = ReservationRepository(apiClient: apiClient);
  final giftRepo = GiftRepository(apiClient: apiClient);
  final notificationRepo = NotificationRepository(apiClient: apiClient);
  final pushRegistration = PushRegistration(
    tokenSource: FirebasePushTokenSource(),
    bindSession: (token) => authRepo.bindDeviceToken(fcmToken: token),
    // Server unbind happens on DELETE /session; local token cleared in unregisterOnLogout.
    clearSession: () async {},
  );
  final prefs = await SharedPreferences.getInstance();
  final lastWishlistMemory = LastWishlistMemory(prefs);
  final shareCoordinator = ShareIntentCoordinator(
    memory: lastWishlistMemory,
    isLoggedIn: () => false, // replaced once WishListApp mounts
    loadOwnedWishlistIds: () async => {},
  );

  runApp(
    WishListApp(
      tokens: DesignTokens.amaneeBrand(),
      authRepository: authRepo,
      socialRepository: socialRepo,
      wishlistRepository: wishlistRepo,
      activityRepository: activityRepo,
      reservationRepository: reservationRepo,
      giftRepository: giftRepo,
      notificationRepository: notificationRepo,
      pushRegistration: pushRegistration,
      shareCoordinator: shareCoordinator,
      shareIntentSource: ReceiveSharingIntentSource(),
      deepLinkRouter: DeepLinkRouter(),
      appLinks: AppLinks(),
    ),
  );
}

class WishListApp extends StatefulWidget {
  final DesignTokens tokens;
  final AuthRepository authRepository;
  final SocialRepository socialRepository;
  final WishlistRepository wishlistRepository;
  final ActivityRepository activityRepository;
  final ReservationRepository reservationRepository;
  final GiftRepository giftRepository;
  final NotificationRepository notificationRepository;
  final PushRegistration pushRegistration;
  final ShareIntentCoordinator shareCoordinator;
  final ShareIntentSource shareIntentSource;
  final DeepLinkRouter deepLinkRouter;
  final AppLinks? appLinks;

  const WishListApp({
    super.key,
    required this.tokens,
    required this.authRepository,
    required this.socialRepository,
    required this.wishlistRepository,
    required this.activityRepository,
    required this.reservationRepository,
    required this.giftRepository,
    required this.notificationRepository,
    required this.pushRegistration,
    required this.shareCoordinator,
    required this.shareIntentSource,
    required this.deepLinkRouter,
    this.appLinks,
  });

  @override
  State<WishListApp> createState() => _WishListAppState();
}

class _WishListAppState extends State<WishListApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  UserProfile? _currentUser;
  int _selectedIndex = -1;
  bool _restoring = true;
  SharePayload? _pendingShare;
  UsernameVo? _pendingFriendUsername;
  InboundLinkBootstrap? _inbound;

  @override
  void initState() {
    super.initState();
    widget.authRepository.apiClient.onUnauthorized = _handleSessionExpired;
    widget.shareCoordinator.isLoggedIn = () => _currentUser != null;
    widget.shareCoordinator.loadOwnedWishlistIds = _loadOwnedWishlistIds;
    _restoreSession();
    _startInbound();
  }

  @override
  void dispose() {
    widget.authRepository.apiClient.onUnauthorized = null;
    _inbound?.dispose();
    super.dispose();
  }

  Future<Set<int>> _loadOwnedWishlistIds() async {
    final lists = await widget.wishlistRepository.fetchMyWishlists();
    return {for (final w in lists) w.id};
  }

  Future<void> _startInbound() async {
    try {
      final bootstrap = InboundLinkBootstrap(
        shareSource: widget.shareIntentSource,
        shareCoordinator: widget.shareCoordinator,
        deepLinkRouter: widget.deepLinkRouter,
        appLinks: widget.appLinks,
        onShareDecision: _onShareDecision,
        onDeepLink: _onDeepLink,
      );
      _inbound = bootstrap;
      await bootstrap.start();
    } catch (_) {
      // Platform channels may be unavailable in tests / without plugins.
    }
  }

  void _handleSessionExpired() {
    if (!mounted) return;
    setState(() {
      _currentUser = null;
      _selectedIndex = -1;
    });
  }

  Future<void> _restoreSession() async {
    UserProfile? restored;
    try {
      final token = await widget.authRepository.tokenStorage.readToken();
      if (token != null) {
        restored = await widget.authRepository.fetchCurrentProfile();
      }
    } catch (_) {
      restored = null;
    }
    if (restored != null) {
      try {
        await widget.pushRegistration.registerAfterLogin();
      } catch (_) {
        // Push bind is best-effort; inbox/email still work (O10B).
      }
    }
    if (!mounted) return;
    setState(() {
      _currentUser = restored;
      _restoring = false;
    });
    if (restored != null) {
      _drainPendingInbound();
    } else {
      if (_pendingFriendUsername != null) {
        _snack(_strings.deepLinkRequireLoginSnack);
      }
      if (_pendingShare != null) {
        _snack(_strings.shareRequireLoginSnack);
      }
    }
  }

  AppStrings get _strings =>
      AppStrings.forLocale(_currentUser?.locale ?? 'es');

  Future<void> _openLegalUri(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      _snack(_strings.legalOpenFailedSnack);
    }
  }

  Future<void> _onShareDecision(ShareIntentDecision decision) async {
    final s = _strings;
    switch (decision.outcome) {
      case ShareIntentOutcome.requireLogin:
        _pendingShare = decision.payload;
        if (!_restoring) {
          _snack(s.shareRequireLoginSnack);
        }
      case ShareIntentOutcome.cannotParse:
        _snack(s.shareCannotParseSnack);
      case ShareIntentOutcome.skipPicker:
        if (_restoring || _currentUser == null) {
          _pendingShare = decision.payload;
          return;
        }
        final wishlistId = decision.wishlistId;
        if (wishlistId == null) {
          await _pickWishlistAndOpenForm(decision.payload);
          return;
        }
        await widget.shareCoordinator.rememberChosenWishlist(wishlistId);
        setState(() => _selectedIndex = 0);
        _snack(s.shareSkipPickerSnack);
        await _openShareItemForm(wishlistId: wishlistId, payload: decision.payload);
      case ShareIntentOutcome.showPicker:
        if (_restoring || _currentUser == null) {
          _pendingShare = decision.payload;
          return;
        }
        setState(() => _selectedIndex = 0);
        _snack(s.shareShowPickerSnack);
        await _pickWishlistAndOpenForm(decision.payload);
    }
  }

  Future<void> _pickWishlistAndOpenForm(SharePayload payload) async {
    if (!payload.canOpenAddItem) return;
    final lists = await widget.wishlistRepository.fetchMyWishlists();
    if (!mounted) return;
    if (lists.isEmpty) {
      _snack(_strings.shareNoWishlistsSnack);
      setState(() => _selectedIndex = 0);
      return;
    }
    final nav = _navKey.currentState;
    if (nav == null) return;
    final chosen = await showDialog<WishlistShell>(
      context: nav.context,
      builder: (dialogCtx) {
        final s = _strings;
        return SimpleDialog(
          title: Text(s.sharePickWishlistTitle),
          children: [
            for (final list in lists)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogCtx).pop(list),
                child: Text(list.title),
              ),
          ],
        );
      },
    );
    if (chosen == null || !mounted) return;
    await widget.shareCoordinator.rememberChosenWishlist(chosen.id);
    await _openShareItemForm(wishlistId: chosen.id, payload: payload);
  }

  Future<void> _openShareItemForm({
    required int wishlistId,
    required SharePayload payload,
  }) async {
    final nav = _navKey.currentState;
    if (nav == null || !payload.canOpenAddItem) return;
    final s = _strings;
    await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          tokens: widget.tokens,
          strings: s,
          itemRepository: ItemRepository(apiClient: widget.authRepository.apiClient),
          wishlistId: wishlistId,
          initialStoreUrl: payload.url?.toString(),
          initialTitle: payload.titleHint.isEmpty ? null : payload.titleHint,
        ),
      ),
    );
  }

  Future<void> _onDeepLink(DeepLinkRouteDecision decision) async {
    switch (decision.route) {
      case DeepLinkRoute.friendProfile:
        final username = decision.username;
        if (username == null) return;
        if (_restoring || _currentUser == null) {
          _pendingFriendUsername = username;
          if (!_restoring) {
            _snack(_strings.deepLinkRequireLoginSnack);
          }
          return;
        }
        await _openFriendWishlists(username);
      case DeepLinkRoute.secretLink:
        final token = decision.shareToken;
        if (token == null) return;
        final host = widget.deepLinkRouter.allowedHosts.first;
        final uri = Uri.https(host, '/s/${token.value}');
        await _openLegalUri(uri);
      case DeepLinkRoute.activityLink:
        final token = decision.activityToken;
        if (token == null) return;
        if (_restoring || _currentUser == null) {
          if (!_restoring) {
            _snack(_strings.deepLinkRequireLoginSnack);
          }
          return;
        }
        setState(() => _selectedIndex = 5);
        final host = widget.deepLinkRouter.allowedHosts.first;
        final uri = Uri.https(host, '/a/${token.value}');
        await _openLegalUri(uri);
      case DeepLinkRoute.safeFailure:
        _snack(_strings.deepLinkUnsupportedSnack);
    }
  }

  Future<void> _openFriendWishlists(UsernameVo username) async {
    setState(() => _selectedIndex = 2);
    final nav = _navKey.currentState;
    if (nav == null) return;
    await nav.push<void>(
      MaterialPageRoute(
        builder: (_) => FriendWishlistsScreen(
          tokens: widget.tokens,
          strings: _strings,
          wishlistRepository: widget.wishlistRepository,
          reservationRepository: widget.reservationRepository,
          giftRepository: widget.giftRepository,
          username: username.value,
        ),
      ),
    );
  }

  void _snack(String message) {
    final ctx = _navKey.currentContext;
    if (ctx == null) return;
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(message)));
  }

  void _drainPendingInbound() {
    final pendingFriend = _pendingFriendUsername;
    if (pendingFriend != null) {
      _pendingFriendUsername = null;
      unawaited(_openFriendWishlists(pendingFriend));
    }
    final pending = _pendingShare;
    if (pending == null || !pending.canOpenAddItem) return;
    _pendingShare = null;
    final raw = '${pending.url} ${pending.titleHint}'.trim();
    unawaited(
      widget.shareCoordinator.handleSharedText(raw).then(_onShareDecision).catchError((_) {
        _pendingShare = pending;
        if (mounted) {
          _snack(_strings.genericError);
        }
      }),
    );
  }

  void _onAuthenticated(UserProfile profile) {
    setState(() => _currentUser = profile);
    _navKey.currentState?.popUntil((route) => route.isFirst);
    unawaited(widget.pushRegistration.registerAfterLogin().catchError((_) => null));
    _drainPendingInbound();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final s = AppStrings.forLocale(_currentUser?.locale ?? 'es');

    // Keep a stable MaterialApp + navigatorKey (needed for share/legal snackbars).
    // Do not also put a changing ValueKey on MaterialApp — that fights GlobalKey.
    // O3: AMANEE brand is light-only — never follow system dark.
    return MaterialApp(
      navigatorKey: _navKey,
      title: t.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(t),
      themeMode: ThemeMode.light,
      home: _buildHome(t, s),
    );
  }

  Widget _buildHome(DesignTokens t, AppStrings s) {
    if (_restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_currentUser == null) {
      return LoginScreen(
        tokens: t,
        strings: s,
        authRepository: widget.authRepository,
        resolveFcmToken: () => widget.pushRegistration.tokenSource.getToken(),
        onAuthenticated: _onAuthenticated,
        onOpenLegalUri: _openLegalUri,
      );
    }
    return _authenticatedShell(t, s);
  }

  // Events home owns brand+avatar in-page (O4); omit AppBar chrome there.
  Widget _authenticatedShell(DesignTokens t, AppStrings s) {
    final onHome = _selectedIndex < 0;
    final shellTokens = DesignTokens.amaneeBrand(
      typographyId: t.typographyId,
      iconStyleId: t.iconStyleId,
      navStructureId: t.navStructureId,
      appName: t.appName,
    );
    final body = Column(
      children: [
        EmailConfirmationBanner(
          tokens: shellTokens,
          strings: s,
          emailConfirmed: _currentUser!.emailConfirmed,
          onResend: _resendConfirmation,
        ),
        Expanded(child: _buildActiveScreen(s)),
      ],
    );
    return AppNavigationShell(
      tokens: shellTokens,
      currentIndex: _selectedIndex == 0 ? 0 : (_selectedIndex == 2 ? 2 : -1),
      onDestinationSelected: _onShellDestinationSelected,
      appBar: onHome ? null : _memberAppBar(shellTokens, s, t),
      items: [
        AppNavDestination(icon: Icons.star_border, label: s.navWishlists),
        AppNavDestination(icon: Icons.add_outlined, label: s.navAdd),
        AppNavDestination(icon: Icons.favorite_border, label: s.navFriends),
      ],
      // Home has no AppBar — keep banner + feed below the status bar.
      body: onHome ? SafeArea(bottom: false, child: body) : body,
    );
  }

  PreferredSizeWidget _memberAppBar(
    DesignTokens shellTokens,
    AppStrings s,
    DesignTokens t,
  ) {
    return AppBar(
      backgroundColor: shellTokens.surface,
      foregroundColor: shellTokens.text,
      title: GestureDetector(
        onTap: () => setState(() => _selectedIndex = -1),
        child: Text(
          t.appName,
          style: TextStyle(
            color: shellTokens.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: s.navAccount,
          onSelected: _onAccountMenuSelected,
          itemBuilder: (context) => [
            PopupMenuItem(value: 'search', child: Text(s.navSearch)),
            PopupMenuItem(value: 'shared', child: Text(s.navShared)),
            PopupMenuItem(value: 'reservations', child: Text(s.navReservations)),
            PopupMenuItem(value: 'notifications', child: Text(s.navNotifications)),
            PopupMenuItem(value: 'activities', child: Text(s.navActivities)),
            PopupMenuItem(value: 'profile', child: Text(s.navProfile)),
          ],
        ),
      ],
    );
  }

  void _onShellDestinationSelected(int idx) {
    if (idx == 1) {
      _openAddSheet();
      return;
    }
    setState(() => _selectedIndex = idx == 0 ? 0 : 2);
  }

  void _onAccountMenuSelected(String value) {
    switch (value) {
      case 'search':
        setState(() => _selectedIndex = 3);
      case 'shared':
        setState(() => _selectedIndex = 1);
      case 'reservations':
        setState(() => _selectedIndex = 6);
      case 'notifications':
        setState(() => _selectedIndex = 7);
      case 'activities':
        setState(() => _selectedIndex = 5);
      case 'profile':
        setState(() => _selectedIndex = 4);
      default:
        break;
    }
  }

  Future<void> _openAddSheet() async {
    final s = AppStrings.forLocale(_currentUser?.locale ?? 'es');
    await showModalBottomSheet<void>(
      context: _navKey.currentContext ?? context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(s.addNewList),
                onTap: () {
                  Navigator.pop(ctx);
                  // Explicit create path with optional event_date (MyWishlists form).
                  setState(() => _selectedIndex = 0);
                },
              ),
              ListTile(
                title: Text(s.addNewGift),
                onTap: () {
                  Navigator.pop(ctx);
                  _openGiftPickerFlow();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openGiftPickerFlow() async {
    const maxLists = 100;
    final s = _strings;
    List<WishlistShell> lists;
    try {
      lists = await widget.wishlistRepository.fetchMyWishlists();
    } catch (_) {
      _snack(s.genericError);
      return;
    }
    if (lists.isEmpty) {
      _snack(s.giftPickerEmpty);
      setState(() => _selectedIndex = 0);
      return;
    }
    final capped = lists.take(maxLists).toList(growable: false);
    if (!mounted) return;
    final nav = _navKey.currentState;
    if (nav == null) return;
    final chosen = await showDialog<WishlistShell>(
      context: nav.context,
      builder: (dialogCtx) {
        return SimpleDialog(
          title: Text(s.sharePickWishlistTitle),
          children: [
            for (final list in capped)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogCtx).pop(list),
                child: Text(list.title),
              ),
          ],
        );
      },
    );
    if (chosen == null || !mounted) return;
    final navAfter = _navKey.currentState;
    if (navAfter == null) return;
    await navAfter.push<bool>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          tokens: widget.tokens,
          strings: s,
          itemRepository: ItemRepository(apiClient: widget.authRepository.apiClient),
          wishlistId: chosen.id,
        ),
      ),
    );
  }

  Future<void> _openWishlistFromEvents(int wishlistId) async {
    final nav = _navKey.currentState;
    if (nav == null) return;
    var canManage = false;
    try {
      final mine = await widget.wishlistRepository.fetchMyWishlists();
      canManage = mine.any((w) => w.id == wishlistId);
    } catch (_) {
      canManage = false;
    }
    if (!mounted) return;
    await nav.push<void>(
      MaterialPageRoute(
        builder: (_) => WishlistDetailScreen(
          tokens: widget.tokens,
          strings: _strings,
          wishlistRepository: widget.wishlistRepository,
          itemRepository: ItemRepository(apiClient: widget.authRepository.apiClient),
          reservationRepository: widget.reservationRepository,
          giftRepository: widget.giftRepository,
          wishlistId: wishlistId,
          canManage: canManage,
        ),
      ),
    );
  }

  Future<void> _resendConfirmation() async {
    final messenger = ScaffoldMessenger.of(context);
    final s = AppStrings.forLocale(_currentUser?.locale ?? 'es');
    try {
      final msg = await widget.authRepository.resendConfirmationEmail();
      messenger.showSnackBar(SnackBar(content: Text(msg.isEmpty ? s.emailConfirmResendButton : msg)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(s.emailConfirmResendButton)));
    }
  }

  Widget _buildActiveScreen(AppStrings s) {
    final builders = <int, Widget Function()>{
      -1: () => _eventsHomeScreen(s),
      0: () => _myWishlistsScreen(s),
      1: () => _sharedWishlistsScreen(s),
      2: () => _friendsOrLock(s),
      3: () => _searchOrLock(s),
      4: () => _profileScreen(s),
      5: () => _activitiesOrLock(s),
      6: () => _reservationsScreen(s),
      7: () => _inboxScreen(s),
    };
    final build = builders[_selectedIndex] ?? (() => _eventsHomeScreen(s));
    return build();
  }

  Widget _eventsHomeScreen(AppStrings s) {
    final t = widget.tokens;
    return EventsHomeScreen(
      tokens: DesignTokens.amaneeBrand(
        typographyId: t.typographyId,
        iconStyleId: t.iconStyleId,
        navStructureId: t.navStructureId,
        appName: t.appName,
      ),
      strings: s,
      repository: EventsHomeRepository(apiClient: widget.authRepository.apiClient),
      currentUser: _currentUser,
      onOpenAccount: () => setState(() => _selectedIndex = 4),
      onAccountMenuSelected: _onAccountMenuSelected,
      onCreateList: () => setState(() => _selectedIndex = 0),
      onOpenWishlist: _openWishlistFromEvents,
    );
  }

  Widget _myWishlistsScreen(AppStrings s) {
    return MyWishlistsScreen(
      tokens: widget.tokens,
      strings: s,
      wishlistRepository: widget.wishlistRepository,
      reservationRepository: widget.reservationRepository,
      giftRepository: widget.giftRepository,
    );
  }

  Widget _sharedWishlistsScreen(AppStrings s) {
    return SharedWishlistsScreen(
      tokens: widget.tokens,
      strings: s,
      wishlistRepository: widget.wishlistRepository,
      reservationRepository: widget.reservationRepository,
      giftRepository: widget.giftRepository,
    );
  }

  Widget _socialLock(AppStrings s) =>
      EmailConfirmationSocialLock(tokens: widget.tokens, strings: s);

  Widget _friendsOrLock(AppStrings s) {
    if (!_currentUser!.emailConfirmed) return _socialLock(s);
    return FriendsListScreen(
      tokens: widget.tokens,
      strings: s,
      socialRepository: widget.socialRepository,
      wishlistRepository: widget.wishlistRepository,
      reservationRepository: widget.reservationRepository,
      giftRepository: widget.giftRepository,
    );
  }

  Widget _searchOrLock(AppStrings s) {
    if (!_currentUser!.emailConfirmed) return _socialLock(s);
    return UserSearchScreen(
      tokens: widget.tokens,
      strings: s,
      socialRepository: widget.socialRepository,
    );
  }

  Widget _profileScreen(AppStrings s) {
    return ProfileSettingsScreen(
      tokens: widget.tokens,
      strings: s,
      user: _currentUser!,
      authRepository: widget.authRepository,
      notificationRepository: widget.notificationRepository,
      onOpenLegalUri: _openLegalUri,
      onProfileUpdated: (profile) => setState(() => _currentUser = profile),
      onSignedOut: () async {
        await widget.pushRegistration.unregisterOnLogout();
        if (!mounted) return;
        setState(() {
          _currentUser = null;
          _selectedIndex = -1;
        });
        _navKey.currentState?.popUntil((route) => route.isFirst);
      },
    );
  }

  Widget _activitiesOrLock(AppStrings s) {
    if (!_currentUser!.emailConfirmed) return _socialLock(s);
    return ActivitiesListScreen(
      activityRepository: widget.activityRepository,
      strings: s,
      tokens: widget.tokens,
    );
  }

  Widget _reservationsScreen(AppStrings s) {
    return MyReservationsScreen(
      tokens: widget.tokens,
      strings: s,
      reservationRepository: widget.reservationRepository,
      giftRepository: widget.giftRepository,
    );
  }

  Widget _inboxScreen(AppStrings s) {
    return InboxScreen(
      tokens: widget.tokens,
      strings: s,
      notificationRepository: widget.notificationRepository,
    );
  }
}
