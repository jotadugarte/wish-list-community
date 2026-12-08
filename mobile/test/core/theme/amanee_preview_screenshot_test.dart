import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/theme/app_navigation_shell.dart';
import 'package:wish_list_mobile/core/theme/app_theme.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/values/domain_values.dart';
import 'package:wish_list_mobile/features/wishlists/my_wishlists_screen.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_repository.dart';

/// Captures My Wishlists under AMANEE DesignTokens via Flutter goldens.
/// Traceability: [REQ-ARCH-001]
void main() {
  final enabled = Platform.environment['AMANEE_PREVIEW'] == '1';

  testWidgets(
    'AMANEE My Wishlists golden from live DesignTokens [REQ-ARCH-001]',
    (tester) async {
      final tokens = DesignTokens.forConfiguration();
      final strings = AppStrings.forLocale('es');
      final repo = _FakeWishlistRepository();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(tokens),
          home: AppNavigationShell(
            tokens: tokens,
            currentIndex: 0,
            onDestinationSelected: (_) {},
            appBar: AppBar(title: Text(tokens.appName)),
            items: [
              AppNavDestination(icon: Icons.star_outline, label: strings.navWishlists),
              AppNavDestination(icon: Icons.add_outlined, label: strings.navAdd),
              AppNavDestination(icon: Icons.favorite_border, label: strings.navFriends),
            ],
            body: MyWishlistsScreen(
              tokens: tokens,
              strings: strings,
              wishlistRepository: repo,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('AMANEE'), findsOneWidget);
      expect(find.text('Cumpleaños de Laura'), findsOneWidget);
      expect(tokens.bg, const Color(0xFFEBF3F6));
      expect(tokens.primary, const Color(0xFF4A5F30));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/amanee_my_wishlists.png'),
      );

      // Copy golden into the Project media path for the owner.
      final golden = File('test/core/theme/goldens/amanee_my_wishlists.png');
      const outPath =
          '/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/media/amanee-design/preview-real-ui.png';
      await golden.copy(outPath);
      expect(File(outPath).lengthSync(), greaterThan(1000));
    },
    skip: !enabled,
  );
}

class _FakeWishlistRepository implements WishlistRepository {
  @override
  Future<List<WishlistShell>> fetchMyWishlists() async {
    return [
      WishlistShell(
        id: 1,
        title: 'Cumpleaños de Laura',
        privacyMode: 'friends',
        ownerUsername: UsernameVo('jader_dev'),
      ),
      WishlistShell(
        id: 2,
        title: 'Baby shower Julián',
        privacyMode: 'friends',
        ownerUsername: UsernameVo('jader_dev'),
      ),
    ];
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
