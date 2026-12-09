import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wish_list_mobile/core/i18n/app_strings.dart';
import 'package:wish_list_mobile/core/network/api_client.dart';
import 'package:wish_list_mobile/core/network/token_storage.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';
import 'package:wish_list_mobile/features/items/item_form_screen.dart';
import 'package:wish_list_mobile/features/items/item_models.dart';
import 'package:wish_list_mobile/features/items/item_repository.dart';
import 'package:wish_list_mobile/features/notifications/notification_master_key.dart';
import 'package:wish_list_mobile/features/notifications/notification_models.dart';
import 'package:wish_list_mobile/features/notifications/notification_prefs_screen.dart';
import 'package:wish_list_mobile/features/notifications/notification_repository.dart';

/// Failing acceptance tests for gift / avisos / profile UX package.
/// Traceability: [REQ-ITEM-003] [REQ-ITEM-006] [REQ-USER-002] [REQ-USER-005]
/// [REQ-NOTIF-001] [REQ-MOB-001]
void main() {
  late AppStrings es;
  late DesignTokens tokens;

  setUp(() {
    es = AppStrings.forLocale('es');
    tokens = DesignTokens.forConfiguration();
  });

  Future<ApiClient> clientWith({
    Map<String, dynamic>? previewBody,
    int previewStatus = 200,
  }) async {
    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.saveToken('t');
    return ApiClient(
      baseUrl: 'https://api.wishlist.test',
      tokenStorage: tokenStorage,
      transport: (req) async {
        if (req.path.endsWith('/link_previews')) {
          return ApiResponse(
            statusCode: previewStatus,
            body: previewBody ??
                const {
                  'title': '',
                  'image_url': '',
                  'source_url': 'https://shop.example/p/1',
                },
          );
        }
        return const ApiResponse(
          statusCode: 422,
          body: {
            'errors': [
              'El precio y la moneda deben ir ambos presentes o ambos vacíos.',
            ],
          },
        );
      },
    );
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    required ApiClient client,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: ItemFormScreen(
          tokens: tokens,
          strings: es,
          itemRepository: ItemRepository(apiClient: client),
          wishlistId: 1,
        ),
      ),
    );
  }

  group('gift form Spanish UX [REQ-ITEM-003] [REQ-USER-002] [REQ-MOB-001]', () {
    testWidgets('priority chips use Spanish labels not English enums', (
      tester,
    ) async {
      await pumpForm(tester, client: await clientWith());

      expect(find.text('low'), findsNothing);
      expect(find.text('medium'), findsNothing);
      expect(find.text('high'), findsNothing);
      expect(find.text('must_have'), findsNothing);
      expect(find.text('Baja'), findsOneWidget);
      expect(find.text('Media'), findsOneWidget);
      expect(find.text('Alta'), findsOneWidget);
      expect(find.text('Imprescindible'), findsOneWidget);
    });

    testWidgets('create/save chrome says regalo not ítem', (tester) async {
      await pumpForm(tester, client: await clientWith());

      expect(find.text('Agregar regalo'), findsOneWidget);
      expect(find.text('Guardar regalo'), findsOneWidget);
      expect(find.textContaining('ítem'), findsNothing);
      expect(find.textContaining('item'), findsNothing);
    });

    testWidgets('currency is a CRC/USD/EUR/MXN selector', (tester) async {
      await pumpForm(tester, client: await clientWith());

      expect(find.byKey(const Key('item_currency_selector')), findsOneWidget);
      for (final code in ['CRC', 'USD', 'EUR', 'MXN']) {
        expect(find.byKey(Key('currency_option_$code')), findsOneWidget);
      }
    });

    testWidgets('currency chip can clear back to blank', (tester) async {
      await pumpForm(tester, client: await clientWith());

      await tester.tap(find.byKey(const Key('currency_option_USD')));
      await tester.pumpAndSettle();
      ChoiceChip usd = tester.widget(find.byKey(const Key('currency_option_USD')));
      expect(usd.selected, isTrue);

      await tester.tap(find.byKey(const Key('currency_option_USD')));
      await tester.pumpAndSettle();
      usd = tester.widget(find.byKey(const Key('currency_option_USD')));
      expect(usd.selected, isFalse);
    });

    testWidgets(
      'save validation error is Spanish and uses primary ink [REQ-USER-002]',
      (tester) async {
        await pumpForm(tester, client: await clientWith());

        await tester.enterText(
          find.widgetWithText(TextField, es.itemTitleLabel),
          'Auriculares',
        );
        await tester.enterText(
          find.widgetWithText(TextField, es.itemPriceLabel),
          '1500',
        );
        // Tap whatever save label is currently rendered (regalo after copy fix).
        final saveLabel = find.text('Guardar regalo').evaluate().isEmpty
            ? find.text(es.saveItemButton)
            : find.text('Guardar regalo');
        await tester.tap(saveLabel);
        await tester.pumpAndSettle();

        const errorCopy =
            'El precio y la moneda deben ir ambos presentes o ambos vacíos.';
        final errorFinder = find.text(errorCopy);
        expect(errorFinder, findsOneWidget);
        final errorText = tester.widget<Text>(errorFinder);
        expect(errorText.style?.color, tokens.primary);
        expect(find.textContaining('missing translation'), findsNothing);
        expect(find.textContaining('translation missing'), findsNothing);
      },
    );
  });

  group('link preview contract [REQ-ITEM-006]', () {
    testWidgets(
      'Usar vista previa fills title/price/currency/image and keeps store separate',
      (tester) async {
        final client = await clientWith(
          previewBody: {
            'title': 'Audífonos inalámbricos',
            'store_name': 'Amazon',
            'image_url': 'https://cdn.example/i.png',
            'source_url': 'https://www.amazon.com/dp/B00TEST',
            'suggested_price_cents': 4999,
            'suggested_currency': 'USD',
          },
        );
        await pumpForm(tester, client: client);

        await tester.enterText(
          find.widgetWithText(TextField, 'Pegar enlace de tienda'),
          'https://www.amazon.com/dp/B00TEST',
        );
        await tester.tap(find.text('Vista previa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Usar vista previa'));
        await tester.pumpAndSettle();

        expect(find.text('Audífonos inalámbricos'), findsWidgets);
        expect(find.text('4999'), findsOneWidget);
        expect(find.text('USD'), findsWidgets);
        expect(find.byKey(const Key('item_store_field')), findsOneWidget);
        expect(find.text('Amazon'), findsWidgets);
        final titleField = tester.widget<TextField>(
          find.widgetWithText(TextField, es.itemTitleLabel),
        );
        expect(titleField.controller?.text, isNot(equals('Amazon')));
      },
    );

    test('store-only preview is not treated as empty', () {
      final preview = LinkPreview.fromJson({
        'title': '',
        'store_name': 'Amazon',
        'image_url': '',
        'source_url': 'https://shop.example/p/1',
      });
      expect(preview.isEmptyPreview, isFalse);
      expect(preview.storeName, 'Amazon');
    });

    testWidgets('invalid URL preview shows URL inválida not blocked copy', (
      tester,
    ) async {
      final client = await clientWith(
        previewStatus: 422,
        previewBody: {
          'errors': ['URL inválida'],
        },
      );
      await pumpForm(tester, client: client);

      await tester.enterText(
        find.widgetWithText(TextField, 'Pegar enlace de tienda'),
        'not-a-url',
      );
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();

      expect(find.text('URL inválida'), findsWidgets);
      expect(
        find.textContaining(
          RegExp(r'no pudimos cargar la vista previa', caseSensitive: false),
        ),
        findsNothing,
      );
    });

    testWidgets('blocked scrape shows clear Spanish failure', (tester) async {
      final client = await clientWith(
        previewBody: {
          'title': '',
          'store_name': '',
          'image_url': '',
          'source_url': 'https://www.amazon.com/dp/BLOCKED',
          'error': 'scrape_blocked',
        },
      );
      await pumpForm(tester, client: client);

      await tester.enterText(
        find.widgetWithText(TextField, 'Pegar enlace de tienda'),
        'https://www.amazon.com/dp/BLOCKED',
      );
      await tester.tap(find.text('Vista previa'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          RegExp(
            r'no (pudimos|pudo).*(cargar|obtener|leer).*(vista previa|enlace|tienda)|tienda bloque|enlace no disponible',
            caseSensitive: false,
          ),
        ),
        findsWidgets,
      );
      expect(find.textContaining('Invalid url'), findsNothing);
    });
  });

  group('notification prefs masters [REQ-NOTIF-001]', () {
    test('prefers API masters snapshot over local recompute', () {
      final snap = NotificationPreferenceSnapshot.fromJson({
        'channels': {
          'friend.request_received': {
            'email': true,
            'in_app': true,
            'push': true,
          },
        },
        'defaults_events': ['friend.request_received'],
        'masters': {'push': false, 'email': true, 'reminders': true},
      });
      expect(snap.masterEnabled(NotificationMasterKey.push), isFalse);
      expect(snap.masterEnabled(NotificationMasterKey.email), isTrue);
      expect(snap.masterEnabled(NotificationMasterKey.reminders), isTrue);
    });

    testWidgets('shows three Spanish masters not raw event keys', (
      tester,
    ) async {
      final tokenStorage = InMemoryTokenStorage();
      await tokenStorage.saveToken('t');
      final client = ApiClient(
        baseUrl: 'https://api.wishlist.test',
        tokenStorage: tokenStorage,
        transport: (req) async {
          return const ApiResponse(
            statusCode: 200,
            body: {
              'notification_preference': {
                'channels': {
                  'friend.request_received': {
                    'email': true,
                    'in_app': true,
                    'push': true,
                  },
                  'gift.thank_you': {
                    'email': true,
                    'in_app': true,
                    'push': false,
                  },
                  'activity.reservation_grace_started': {
                    'email': false,
                    'in_app': true,
                    'push': true,
                  },
                },
                'defaults_events': [
                  'friend.request_received',
                  'gift.thank_you',
                  'activity.reservation_grace_started',
                ],
              },
            },
          );
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: NotificationPrefsScreen(
            notificationRepository: NotificationRepository(apiClient: client),
            strings: es,
            tokens: tokens,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pref_master_push')), findsOneWidget);
      expect(find.byKey(const Key('pref_master_email')), findsOneWidget);
      expect(find.byKey(const Key('pref_master_reminders')), findsOneWidget);
      expect(find.textContaining('friend.request_received'), findsNothing);
      expect(find.textContaining('gift.thank_you'), findsNothing);
      expect(find.text('Teléfono'), findsWidgets);
      expect(find.text('Correo'), findsWidgets);
      expect(
        find.textContaining(RegExp(r'recordatorio', caseSensitive: false)),
        findsWidgets,
      );
    });
  });

  group('profile photo Spanish errors [REQ-USER-005]', () {
    test('keeps readable Spanish photo failures distinct from generic fallback', () {
      expect(
        es.errorMessage(
          const ApiException(
            statusCode: 422,
            message: 'Esa foto es demasiado grande.',
          ),
        ),
        equals('Esa foto es demasiado grande.'),
      );
      expect(
        es.errorMessage(
          const ApiException(
            statusCode: 422,
            message: 'Elige una foto para subir.',
          ),
        ),
        equals('Elige una foto para subir.'),
      );
      expect(es.profilePhotoPermissionError.toLowerCase(), contains('permiso'));
      expect(es.profilePhotoNetworkError.toLowerCase(), contains('red'));
      expect(es.profilePhotoPermissionError, isNot(equals(es.genericError)));
      expect(es.profilePhotoNetworkError, isNot(equals(es.genericError)));
      expect(
        es.profilePhotoErrorMessage(
          const ApiException(
            statusCode: 503,
            message: 'profile photo upload failed',
          ),
        ),
        equals(es.profilePhotoNetworkError),
      );
    });
  });
}
