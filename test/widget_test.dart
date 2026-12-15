import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gz_store/core/router/app_router.dart';
import 'package:gz_store/core/utils/share_text.dart';
import 'package:gz_store/models/payment_card.dart';
import 'package:gz_store/models/product.dart';
import 'package:gz_store/models/review.dart';
import 'package:gz_store/providers/cart_provider.dart';
import 'package:gz_store/providers/payment_methods_provider.dart';
import 'package:gz_store/providers/reviews_provider.dart';
import 'package:gz_store/services/catalog_repository.dart';
import 'package:gz_store/services/local_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
  });

  group('Product.fromJson', () {
    test('parses JSON numbers with toDouble', () {
      final Product product = Product.fromJson(<String, dynamic>{
        'id': 7,
        'title': 'XP-Pen Deco',
        'price': 24818,
        'oldPrice': 31999,
        'rating': 4,
        'category': 'tablets',
        'image': 'p_tablet',
      });

      expect(product.id, '7');
      expect(product.price, 24818.0);
      expect(product.oldPrice, 31999.0);
      expect(product.category, ProductCategory.tablets);
      expect(product.discountPercent, 22);
    });

    test('falls back to zero for malformed prices', () {
      final Product product = Product.fromJson(<String, dynamic>{
        'id': 'x',
        'title': 'Broken',
        'price': 'n/a',
      });

      expect(product.price, 0);
      expect(product.oldPrice, isNull);
    });
  });

  group('resolveDeepLink', () {
    test('maps app links to in-app locations', () {
      expect(resolveDeepLink(Uri.parse('gz://product/12')), '/product/12');
      expect(resolveDeepLink(Uri.parse('gz://orders')), '/orders');
      expect(resolveDeepLink(Uri.parse('gz://favorites')), '/favorites');
      expect(resolveDeepLink(Uri.parse('https://gz.store/cart')), '/cart');
      expect(resolveDeepLink(Uri.parse('gz://unknown')), isNull);
    });

    test('maps the narxoz campus scheme to in-app locations', () {
      expect(
        resolveDeepLink(Uri.parse('narxoz://store/product/12')),
        '/product/12',
      );
      expect(resolveDeepLink(Uri.parse('narxoz://store/cart')), '/cart');
      expect(
        resolveDeepLink(Uri.parse('narxoz://store/favorites')),
        '/favorites',
      );
      expect(resolveDeepLink(Uri.parse('narxoz://other/product/12')), isNull);
      expect(resolveDeepLink(Uri.parse('narxoz://store/unknown')), isNull);
    });
  });

  group('product share payload', () {
    test('builds a public link the router resolves as a deep link', () {
      expect(productShareUrl('12'), 'https://gz.store/product/12');
      expect(resolveDeepLink(Uri.parse(productShareUrl('12'))), '/product/12');
    });

    test('includes the product name, price and link', () {
      const Product product = Product(
        id: '7',
        title: 'XP-Pen Deco',
        category: ProductCategory.tablets,
        price: 24818.19,
        image: 'p_tablet',
      );

      expect(
        productShareText(product),
        'XP-Pen Deco — 24 818.19 ₸\nhttps://gz.store/product/7',
      );
    });
  });

  group('CartProvider', () {
    Product buildProduct(String id, double price) => Product(
      id: id,
      title: 'Product $id',
      category: ProductCategory.tablets,
      price: price,
      image: 'p_tablet',
    );

    test('adds, merges and totals only selected items', () {
      final CartProvider cart = CartProvider();

      cart.add(buildProduct('1', 1000));
      cart.add(buildProduct('1', 1000));
      cart.add(buildProduct('2', 500));

      expect(cart.totalCount, 3);
      expect(cart.selectedTotal, 2500);

      cart.toggleSelected('2');

      expect(cart.selectedTotal, 2000);
      expect(cart.selectedQuantity, 2);
      expect(cart.allSelected, isFalse);

      cart.setAllSelected(true);
      expect(cart.allSelected, isTrue);
    });

    test('persists and restores from disk', () async {
      final CartProvider cart = CartProvider();
      cart.add(buildProduct('1', 1500), quantity: 2);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      final CartProvider restored = CartProvider();
      expect(restored.totalCount, 2);
      expect(restored.items.first.product.id, '1');
    });
  });

  group('ReviewsProvider', () {
    test('merges sample reviews into products but not into history', () async {
      final ReviewsProvider reviews = ReviewsProvider();
      expect(reviews.all, isEmpty);
      expect(reviews.forProduct('1'), hasLength(3));
      expect(reviews.forProduct('2'), hasLength(2));
      expect(reviews.byUser('nu***@example.com'), isEmpty);

      reviews.add(
        const Review(
          id: 'r1',
          author: 'Nursultan',
          rating: 4,
          date: 'today',
          text: 'Comfortable pen.',
          productId: '9',
          productTitle: 'Deco Pro MW',
          productImage: 'hero_deco',
          userKey: 'nu***@example.com',
          photoPaths: <String>['/tmp/gz_review_1.jpg'],
        ),
      );

      expect(reviews.forProduct('9'), hasLength(4));
      expect(reviews.forProduct('9').first.id, 'r1');
      expect(reviews.byUser('nu***@example.com'), hasLength(1));
      expect(reviews.byUser('other@example.com'), isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      final ReviewsProvider restored = ReviewsProvider();
      expect(restored.all, hasLength(1));
      expect(restored.all.single.productTitle, 'Deco Pro MW');
      expect(restored.all.single.photoPaths, <String>['/tmp/gz_review_1.jpg']);
      expect(
        restored.byUser('nu***@example.com').single.text,
        'Comfortable pen.',
      );
      expect(restored.forProduct('9'), hasLength(4));
    });

    test(
      'review JSON keeps uploaded photo paths and stays backward compatible',
      () {
        const Review review = Review(
          id: 'r2',
          author: 'You',
          rating: 5,
          date: 'today',
          text: 'Great tablet.',
          photoPaths: <String>[
            '/data/gz_review_a.jpg',
            '/data/gz_review_b.jpg',
          ],
        );

        final Review restored = Review.fromJson(review.toJson());
        expect(restored.photoPaths, hasLength(2));
        expect(restored.photoPaths.first, '/data/gz_review_a.jpg');

        // Older saved reviews have no photoPaths entry at all.
        final Review legacy = Review.fromJson(<String, dynamic>{
          'id': 'r3',
          'author': 'You',
          'rating': 4,
          'date': 'yesterday',
          'text': 'Still works.',
        });
        expect(legacy.photoPaths, isEmpty);
        expect(legacy.photos, isEmpty);
      },
    );
  });

  group('PaymentCard', () {
    test('validates number, expiry, CVV and detects the brand', () {
      expect(PaymentCard.isValidNumber('4242 4242 4242 4242'), isTrue);
      expect(PaymentCard.isValidNumber('4242 4242 4242 4241'), isFalse);
      expect(PaymentCard.isValidNumber('1234'), isFalse);

      final DateTime now = DateTime(2026, 12, 12);
      expect(PaymentCard.isValidExpiry('12/30', now: now), isTrue);
      expect(PaymentCard.isValidExpiry('12/26', now: now), isTrue);
      expect(PaymentCard.isValidExpiry('11/26', now: now), isFalse);
      expect(PaymentCard.isValidExpiry('13/30', now: now), isFalse);
      expect(PaymentCard.isValidExpiry('1230', now: now), isFalse);

      expect(PaymentCard.isValidCvv('123'), isTrue);
      expect(PaymentCard.isValidCvv('1234'), isTrue);
      expect(PaymentCard.isValidCvv('12'), isFalse);

      expect(PaymentCard.brandFor('4242 4242 4242 4242'), 'Visa');
      expect(PaymentCard.brandFor('5555 5555 5555 4444'), 'Mastercard');
      expect(PaymentCard.brandFor('3782 822463 10005'), 'Amex');
      expect(PaymentCard.brandFor('6011 1111 1111 1117'), 'Card');
    });
  });

  group('PaymentMethodsProvider', () {
    test('keeps cards per account, restores and deletes them', () async {
      final PaymentMethodsProvider cards = PaymentMethodsProvider();
      expect(cards.all, isEmpty);
      expect(cards.cardsFor('ai****@example.com'), isEmpty);

      cards.add(
        const PaymentCard(
          id: 'c1',
          holder: 'Aigerim S.',
          last4: '4242',
          expiry: '12/30',
          brand: 'Visa',
          accountKey: 'ai****@example.com',
        ),
      );

      expect(cards.cardsFor('ai****@example.com'), hasLength(1));
      expect(cards.cardsFor('other@example.com'), isEmpty);
      expect(
        cards.cardsFor('ai****@example.com').single.maskedNumber,
        '•••• •••• •••• 4242',
      );

      await Future<void>.delayed(const Duration(milliseconds: 20));

      final PaymentMethodsProvider restored = PaymentMethodsProvider();
      expect(restored.cardsFor('ai****@example.com'), hasLength(1));
      expect(
        restored.cardsFor('ai****@example.com').single.holder,
        'Aigerim S.',
      );

      restored.remove('c1');
      expect(restored.cardsFor('ai****@example.com'), isEmpty);
    });
  });

  group('CatalogRepository.parse', () {
    test('reads products and ignores remote review payloads', () {
      const String body = '''
      {
        "products": [
          {"id": "1", "title": "Deco", "price": 10.5, "category": "tablets"}
        ],
        "reviews": [
          {"id": "r1", "author": "Maria", "rating": 5, "date": "now", "text": "ok"}
        ]
      }
      ''';

      final CatalogSnapshot snapshot = CatalogRepository().parse(body);

      expect(snapshot.products, hasLength(1));
      expect(snapshot.products.first.price, 10.5);
    });
  });
}
