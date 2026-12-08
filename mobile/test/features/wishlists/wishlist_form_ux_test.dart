import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/core/values/cr_date_format.dart';
import 'package:wish_list_mobile/features/wishlists/my_wishlists_screen.dart';
import 'package:wish_list_mobile/features/wishlists/wishlist_repository.dart';

// [REQ-WISH-004] New-list form: CR dd/mm/yyyy display + roomier field spacing.
void main() {
  test('CrDateFormat renders Costa Rica day/month/year [REQ-WISH-004]', () {
    expect(
      CrDateFormat.format(DateTime(2026, 12, 25)),
      equals('25/12/2026'),
    );
  });

  testWidgets(
    'MyWishlistsScreen create form uses roomier gaps and CR date display [REQ-WISH-004]',
    (tester) async {
      final tokenStorage = InMemoryTokenStorage();
      await tokenStorage.saveToken('t');
      final client = ApiClient(
        baseUrl: 'https://api.wishlist.test',
        tokenStorage: tokenStorage,
        transport: (_) async => const ApiResponse(
          statusCode: 200,
          body: {'wishlists': []},
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyWishlistsScreen(
              tokens: DesignTokens.forConfiguration(),
              strings: AppStrings.forLocale('es'),
              wishlistRepository: WishlistRepository(apiClient: client),
              initialEventDateForTest: DateTime(2026, 12, 25),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('25/12/2026'), findsOneWidget);
      expect(find.byKey(const Key('wishlist_form_field_gap')), findsWidgets);
      final gaps = tester.widgetList<SizedBox>(
        find.byKey(const Key('wishlist_form_field_gap')),
      );
      expect(gaps.every((box) => (box.height ?? 0) >= 16), isTrue);
    },
  );
}
