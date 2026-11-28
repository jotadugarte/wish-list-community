import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/items/item_form_screen.dart';
import 'package:wish_list_mobile/features/items/item_models.dart';
import 'package:wish_list_mobile/features/items/item_repository.dart';

void main() {
  test('LinkPreview parses suggested money fields [REQ-ITEM-006]', () {
    final preview = LinkPreview.fromJson({
      'title': 'Gadget',
      'image_url': 'https://cdn.example/i.png',
      'source_url': 'https://shop.example/p/1',
      'suggested_price_cents': 1999,
      'suggested_currency': 'USD',
    });
    expect(preview.suggestedPriceCents, 1999);
    expect(preview.suggestedCurrency, 'USD');
  });

  test('LinkPreview allows null suggested money [REQ-ITEM-006]', () {
    final preview = LinkPreview.fromJson({
      'title': 'Gadget',
      'image_url': '',
      'source_url': 'https://shop.example/p/1',
    });
    expect(preview.suggestedPriceCents, isNull);
    expect(preview.suggestedCurrency, isNull);
  });

  testWidgets(
    'confirm preview fills price and currency [REQ-ITEM-006] [REQ-MOB-001]',
    (tester) async {
      final client = await _clientWithPreview({
        'title': 'Preview Title',
        'image_url': 'https://cdn.example/i.png',
        'source_url': 'https://shop.example/p/1',
        'suggested_price_cents': 1999,
        'suggested_currency': 'USD',
      });

      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: ItemFormScreen(
            tokens: DesignTokens.forConfiguration(),
            strings: AppStrings.forLocale('es'),
            itemRepository: ItemRepository(apiClient: client),
            wishlistId: 1,
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Pegar enlace de tienda'),
        'https://shop.example/p/1',
      );
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar vista previa'));
      await tester.pumpAndSettle();

      expect(find.text('1999'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
    },
  );

  testWidgets(
    'second preview URL replaces suggested price [REQ-ITEM-006] O3A',
    (tester) async {
      var calls = 0;
      final tokenStorage = InMemoryTokenStorage();
      await tokenStorage.saveToken('t');
      final client = ApiClient(
        baseUrl: 'https://api.wishlist.test',
        tokenStorage: tokenStorage,
        transport: (req) async {
          if (req.path.endsWith('/link_previews')) {
            calls += 1;
            if (calls == 1) {
              return const ApiResponse(
                statusCode: 200,
                body: {
                  'title': 'First',
                  'image_url': '',
                  'source_url': 'https://shop.example/a',
                  'suggested_price_cents': 1000,
                  'suggested_currency': 'USD',
                },
              );
            }
            return const ApiResponse(
              statusCode: 200,
              body: {
                'title': 'Second',
                'image_url': '',
                'source_url': 'https://shop.example/b',
                'suggested_price_cents': 2500,
                'suggested_currency': 'CRC',
              },
            );
          }
          return const ApiResponse(statusCode: 201, body: {'item': {}});
        },
      );

      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: ItemFormScreen(
            tokens: DesignTokens.forConfiguration(),
            strings: AppStrings.forLocale('es'),
            itemRepository: ItemRepository(apiClient: client),
            wishlistId: 1,
          ),
        ),
      );

      final urlField = find.widgetWithText(TextField, 'Pegar enlace de tienda');
      await tester.enterText(urlField, 'https://shop.example/a');
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar vista previa'));
      await tester.pumpAndSettle();
      expect(find.text('1000'), findsOneWidget);

      await tester.enterText(urlField, 'https://shop.example/b');
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar vista previa'));
      await tester.pumpAndSettle();
      expect(find.text('2500'), findsOneWidget);
      expect(find.text('CRC'), findsOneWidget);
    },
  );

  testWidgets(
    'empty suggestion leaves manual price alone [REQ-ITEM-006] O1A',
    (tester) async {
      final client = await _clientWithPreview({
        'title': 'Preview Title',
        'image_url': '',
        'source_url': 'https://shop.example/p/1',
      });

      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: ItemFormScreen(
            tokens: DesignTokens.forConfiguration(),
            strings: AppStrings.forLocale('es'),
            itemRepository: ItemRepository(apiClient: client),
            wishlistId: 1,
            existing: WishlistItem(
              id: 9,
              wishlistId: 1,
              title: 'Existing',
              priority: 'medium',
              position: 0,
              priceCents: 777,
              currency: 'EUR',
              links: const [],
              images: const [],
            ),
          ),
        ),
      );

      expect(find.text('777'), findsOneWidget);
      expect(find.text('EUR'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Pegar enlace de tienda'),
        'https://shop.example/p/1',
      );
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar vista previa'));
      await tester.pumpAndSettle();

      expect(find.text('777'), findsOneWidget);
      expect(find.text('EUR'), findsOneWidget);
    },
  );

  testWidgets(
    'share sheet initial URL can preview suggested price [REQ-MOB-002] O6A',
    (tester) async {
      final client = await _clientWithPreview({
        'title': 'Shared',
        'image_url': '',
        'source_url': 'https://shop.example/share',
        'suggested_price_cents': 4200,
        'suggested_currency': 'USD',
      });

      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: ItemFormScreen(
            tokens: DesignTokens.forConfiguration(),
            strings: AppStrings.forLocale('es'),
            itemRepository: ItemRepository(apiClient: client),
            wishlistId: 1,
            initialStoreUrl: 'https://shop.example/share',
          ),
        ),
      );

      expect(find.text('https://shop.example/share'), findsWidgets);
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar vista previa'));
      await tester.pumpAndSettle();
      expect(find.text('4200'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
    },
  );
}

Future<ApiClient> _clientWithPreview(Map<String, Object?> body) async {
  final tokenStorage = InMemoryTokenStorage();
  await tokenStorage.saveToken('t');
  return ApiClient(
    baseUrl: 'https://api.wishlist.test',
    tokenStorage: tokenStorage,
    transport: (req) async {
      if (req.path.endsWith('/link_previews')) {
        return ApiResponse(statusCode: 200, body: body);
      }
      return const ApiResponse(
        statusCode: 201,
        body: {
          'item': {
            'id': 1,
            'wishlist_id': 1,
            'title': 'x',
            'priority': 'medium',
            'position': 0,
            'links': [],
            'images': [],
          },
        },
      );
    },
  );
}
