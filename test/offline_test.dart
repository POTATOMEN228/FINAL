import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gz_store/app.dart';
import 'package:gz_store/core/theme/app_theme.dart';
import 'package:gz_store/models/delivery_address.dart';
import 'package:gz_store/models/payment_card.dart';
import 'package:gz_store/models/product.dart';
import 'package:gz_store/providers/addresses_provider.dart';
import 'package:gz_store/providers/cart_provider.dart';
import 'package:gz_store/providers/favorites_provider.dart';
import 'package:gz_store/providers/orders_provider.dart';
import 'package:gz_store/providers/payment_methods_provider.dart';
import 'package:gz_store/providers/products_provider.dart';
import 'package:gz_store/providers/profile_provider.dart';
import 'package:gz_store/providers/reviews_provider.dart';
import 'package:gz_store/providers/theme_provider.dart';
import 'package:gz_store/screens/address/delivery_address_screen.dart';
import 'package:gz_store/screens/checkout/checkout_screen.dart';
import 'package:gz_store/screens/home/home_screen.dart';
import 'package:gz_store/screens/product/product_screen.dart';
import 'package:gz_store/services/catalog_repository.dart';
import 'package:gz_store/services/connectivity_service.dart';
import 'package:gz_store/services/local_storage.dart';
import 'package:gz_store/services/secure_storage_service.dart';

const Product _deco = Product(
  id: '1',
  title: 'XPpen Deco 01 V3',
  subtitle: 'graphics tablet',
  category: ProductCategory.tablets,
  price: 24818.19,
  image: 'p_tablet',
  rating: 4.5,
  soldCount: 100,
);

class _FakeCatalogRepository extends CatalogRepository {
  _FakeCatalogRepository({
    this.cachedSnapshot,
    this.fetchSnapshot,
    this.fetchError,
  });

  final CatalogSnapshot? cachedSnapshot;
  final CatalogSnapshot? fetchSnapshot;
  final CatalogException? fetchError;
  int fetchCalls = 0;

  @override
  CatalogSnapshot? cached() => cachedSnapshot;

  @override
  Future<CatalogSnapshot> fetch() async {
    fetchCalls++;
    final CatalogException? error = fetchError;
    if (error != null) {
      throw error;
    }
    return fetchSnapshot ?? const CatalogSnapshot(products: <Product>[]);
  }
}

class _FakeSecureStorage extends SecureStorageService {
  String? token;

  @override
  Future<String?> readSession() async => token;

  @override
  Future<void> saveSession(String value) async => token = value;

  @override
  Future<void> clearSession() async => token = null;
}

ConnectivityService _offlineConnectivity({
  InternetStatus initialStatus = InternetStatus.offline,
}) {
  return ConnectivityService(
    autoStart: false,
    initialStatus: initialStatus,
    checkInterfaces: () async => <ConnectivityResult>[ConnectivityResult.none],
    interfaceChanges: const Stream<List<ConnectivityResult>>.empty(),
    reachabilityProbe: () async => false,
    probeTimeout: const Duration(milliseconds: 100),
    refreshInterval: Duration.zero,
  );
}

Future<void> _useLargeScreen(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Future<ProfileProvider> _signedInProfile() async {
  final ProfileProvider profile = ProfileProvider(
    secureStorage: _FakeSecureStorage(),
    initialStatus: AuthStatus.signedOut,
  );
  await profile.signIn(email: 'artist@example.com', name: 'Artist');
  return profile;
}

Widget _app({
  required Widget home,
  required ConnectivityService connectivity,
  required ProductsProvider catalog,
  ProfileProvider? profile,
  CartProvider? cart,
  FavoritesProvider? favorites,
  ReviewsProvider? reviews,
  AddressesProvider? addresses,
  PaymentMethodsProvider? paymentMethods,
  OrdersProvider? orders,
}) {
  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<ThemeProvider>.value(
        value: ThemeProvider(isDark: false),
      ),
      ChangeNotifierProvider<ConnectivityService>.value(value: connectivity),
      ChangeNotifierProvider<ProductsProvider>.value(value: catalog),
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? CartProvider()),
      ChangeNotifierProvider<FavoritesProvider>.value(
        value: favorites ?? FavoritesProvider(),
      ),
      ChangeNotifierProvider<ReviewsProvider>.value(
        value: reviews ?? ReviewsProvider(),
      ),
      ChangeNotifierProvider<AddressesProvider>.value(
        value: addresses ?? AddressesProvider(),
      ),
      ChangeNotifierProvider<PaymentMethodsProvider>.value(
        value: paymentMethods ?? PaymentMethodsProvider(),
      ),
      ChangeNotifierProvider<OrdersProvider>.value(
        value: orders ?? OrdersProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>.value(
        value: profile ??
            ProfileProvider(
              secureStorage: _FakeSecureStorage(),
              initialStatus: AuthStatus.guest,
            ),
      ),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: home),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
  });

  group('ConnectivityService', () {
    test('treats missing network interfaces as offline without probing', () async {
      bool probed = false;
      final ConnectivityService service = ConnectivityService(
        autoStart: false,
        initialStatus: InternetStatus.checking,
        checkInterfaces: () async => <ConnectivityResult>[
          ConnectivityResult.none,
        ],
        interfaceChanges: const Stream<List<ConnectivityResult>>.empty(),
        reachabilityProbe: () async {
          probed = true;
          return true;
        },
        refreshInterval: Duration.zero,
      );
      addTearDown(service.dispose);

      expect(service.isChecking, isTrue);
      expect(await service.checkNow(), isFalse);
      expect(service.isOffline, isTrue);
      expect(probed, isFalse);
    });

    test('requires an actual reachability probe and notifies transitions', () async {
      bool reachable = false;
      int notifications = 0;
      final ConnectivityService service = ConnectivityService(
        autoStart: false,
        initialStatus: InternetStatus.checking,
        checkInterfaces: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
        interfaceChanges: const Stream<List<ConnectivityResult>>.empty(),
        reachabilityProbe: () async => reachable,
        probeTimeout: const Duration(milliseconds: 100),
        refreshInterval: Duration.zero,
      );
      addTearDown(service.dispose);
      service.addListener(() => notifications++);

      expect(await service.checkNow(), isFalse);
      expect(service.isOffline, isTrue);

      reachable = true;
      expect(await service.checkNow(), isTrue);
      expect(service.isOnline, isTrue);
      expect(notifications, 2);
    });

    test('interface loss flips the status to offline', () async {
      final StreamController<List<ConnectivityResult>> changes =
          StreamController<List<ConnectivityResult>>.broadcast();
      final ConnectivityService service = ConnectivityService(
        autoStart: true,
        initialStatus: InternetStatus.checking,
        checkInterfaces: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
        interfaceChanges: changes.stream,
        reachabilityProbe: () async => true,
        probeTimeout: const Duration(milliseconds: 100),
        refreshInterval: Duration.zero,
      );
      addTearDown(() async {
        service.dispose();
        await changes.close();
      });

      expect(await service.ensureChecked(), isTrue);
      expect(service.isOnline, isTrue);

      changes.add(<ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(service.isOffline, isTrue);
    });
  });

  group('ProductsProvider offline handling', () {
    test('offline without cache fails without calling the network', () async {
      final _FakeCatalogRepository repository = _FakeCatalogRepository();
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await catalog.load(force: true);

      expect(catalog.status, CatalogStatus.error);
      expect(catalog.hasData, isFalse);
      expect(repository.fetchCalls, 0);
      expect(catalog.errorMessage, contains('No internet connection'));
    });

    test('offline with cache keeps saved products and marks them offline', () async {
      final _FakeCatalogRepository repository = _FakeCatalogRepository(
        cachedSnapshot: const CatalogSnapshot(products: <Product>[_deco]),
      );
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await catalog.load(force: true);

      expect(catalog.status, CatalogStatus.success);
      expect(catalog.hasData, isTrue);
      expect(catalog.fromCache, isTrue);
      expect(catalog.visibleProducts.single.title, _deco.title);
      expect(repository.fetchCalls, 0);
      expect(catalog.errorMessage, contains('Showing saved catalog'));
    });

    test('failed refresh keeps cached products marked as saved data', () async {
      final _FakeCatalogRepository repository = _FakeCatalogRepository(
        cachedSnapshot: const CatalogSnapshot(products: <Product>[_deco]),
        fetchError: const CatalogException(
          'Request timed out. Check your connection and try again.',
        ),
      );
      final ConnectivityService connectivity = ConnectivityService(
        autoStart: false,
        initialStatus: InternetStatus.online,
        checkInterfaces: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
        interfaceChanges: const Stream<List<ConnectivityResult>>.empty(),
        reachabilityProbe: () async => true,
        refreshInterval: Duration.zero,
      );
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await catalog.load(force: true);

      expect(catalog.status, CatalogStatus.success);
      expect(catalog.hasData, isTrue);
      expect(catalog.fromCache, isTrue);
      expect(catalog.errorMessage, contains('timed out'));
      expect(repository.fetchCalls, 1);
    });
  });

  group('Offline UI', () {
    testWidgets('home shows offline carousel placeholder and Retry snackbar', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      final _FakeCatalogRepository repository = _FakeCatalogRepository();
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await tester.pumpWidget(
        _app(
          home: const HomeScreen(),
          connectivity: connectivity,
          catalog: catalog,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('No internet connection. Unable to load banner.'),
        findsOneWidget,
      );
      expect(
        find.text('No internet connection. Unable to load products.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.wifi_off_rounded), findsWidgets);

      await tester.tap(find.text('Retry').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Still offline. Please check your connection.'),
        findsOneWidget,
      );
      expect(
        find.text('No internet connection. Unable to load banner.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('offline retry reloads the shared catalog once online', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      bool reachable = false;
      final ConnectivityService connectivity = ConnectivityService(
        autoStart: false,
        initialStatus: InternetStatus.offline,
        checkInterfaces: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
        interfaceChanges: const Stream<List<ConnectivityResult>>.empty(),
        reachabilityProbe: () async => reachable,
        probeTimeout: const Duration(milliseconds: 100),
        refreshInterval: Duration.zero,
      );
      final _FakeCatalogRepository repository = _FakeCatalogRepository(
        fetchSnapshot: const CatalogSnapshot(products: <Product>[_deco]),
      );
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await tester.pumpWidget(
        _app(
          home: const HomeScreen(),
          connectivity: connectivity,
          catalog: catalog,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No internet connection. Unable to load banner.'),
        findsOneWidget,
      );

      reachable = true;
      await tester.tap(find.text('Retry').first);
      await tester.pumpAndSettle();

      expect(
        find.text('No internet connection. Unable to load banner.'),
        findsNothing,
      );
      expect(catalog.status, CatalogStatus.success);
      expect(catalog.hasData, isTrue);
      expect(catalog.fromCache, isFalse);
      expect(repository.fetchCalls, greaterThanOrEqualTo(1));
      expect(find.text(_deco.title), findsWidgets);
    });

    testWidgets('cached catalog stays usable offline with a saved-data notice', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      final _FakeCatalogRepository repository = _FakeCatalogRepository(
        cachedSnapshot: const CatalogSnapshot(products: <Product>[_deco]),
      );
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await tester.pumpWidget(
        _app(
          home: const HomeScreen(),
          connectivity: connectivity,
          catalog: catalog,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("You're offline. Showing saved catalog data."),
        findsOneWidget,
      );
      expect(find.text(_deco.title), findsWidgets);
      expect(
        find.text('No internet connection. Unable to load banner.'),
        findsOneWidget,
      );
      expect(repository.fetchCalls, 0);
    });

    testWidgets('checkout blocks placing an order while offline', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      final ProfileProvider profile = await _signedInProfile();
      final String accountKey = profile.profile.accountId;
      final CartProvider cart = CartProvider()..add(_deco);
      final AddressesProvider addresses = AddressesProvider();
      const DeliveryAddress address = DeliveryAddress(
        id: 'home',
        country: 'Kazakhstan',
        city: 'Almaty',
        street: 'Chehov koshesi',
        house: '20A',
      );
      addresses.save(accountKey, address);
      addresses.select(accountKey, address.id);
      final PaymentMethodsProvider paymentMethods = PaymentMethodsProvider()
        ..add(
          PaymentCard(
            id: 'card1',
            holder: 'Artist',
            last4: '4242',
            expiry: '12/30',
            brand: 'Visa',
            accountKey: accountKey,
          ),
        );
      final OrdersProvider orders = OrdersProvider();
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: _FakeCatalogRepository(),
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await tester.pumpWidget(
        _app(
          home: const CheckoutScreen(),
          connectivity: connectivity,
          catalog: catalog,
          profile: profile,
          cart: cart,
          addresses: addresses,
          paymentMethods: paymentMethods,
          orders: orders,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'You are offline. Connect to the internet to place your order.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Place order'));
      await tester.tap(find.text('Place order'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text(
          'No internet connection. Connect to the internet to place your order.',
        ),
        findsOneWidget,
      );
      expect(orders.orders, isEmpty);
      expect(cart.totalCount, 1);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('review composer blocks photos and publishing while offline', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      final ProfileProvider profile = await _signedInProfile();
      final ReviewsProvider reviews = ReviewsProvider();
      final _FakeCatalogRepository repository = _FakeCatalogRepository(
        cachedSnapshot: const CatalogSnapshot(products: <Product>[_deco]),
      );
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: repository,
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });
      await catalog.load(force: true);

      await tester.pumpWidget(
        _app(
          home: const ProductScreen(productId: '1'),
          connectivity: connectivity,
          catalog: catalog,
          profile: profile,
          reviews: reviews,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Write a review').first);
      await tester.tap(find.text('Write a review').first);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Connect to the internet to publish a review'),
        findsOneWidget,
      );

      await tester.tap(find.text('Add photos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text(
          'No internet connection. Connect to the internet to add photos.',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byType(TextField).last,
        'Great tablet for drawing.',
      );
      await tester.tap(find.text('Publish review'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text(
          'No internet connection. Connect to the internet to publish your review.',
        ),
        findsOneWidget,
      );
      expect(reviews.all, isEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('app shell shows a global offline banner', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      final ProfileProvider profile = await _signedInProfile();
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: _FakeCatalogRepository(),
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: <SingleChildWidget>[
            ChangeNotifierProvider<ThemeProvider>.value(
              value: ThemeProvider(isDark: false),
            ),
            ChangeNotifierProvider<ConnectivityService>.value(
              value: connectivity,
            ),
            ChangeNotifierProvider<ProductsProvider>.value(value: catalog),
            ChangeNotifierProvider<CartProvider>.value(value: CartProvider()),
            ChangeNotifierProvider<FavoritesProvider>.value(
              value: FavoritesProvider(),
            ),
            ChangeNotifierProvider<ReviewsProvider>.value(
              value: ReviewsProvider(),
            ),
            ChangeNotifierProvider<AddressesProvider>.value(
              value: AddressesProvider(),
            ),
            ChangeNotifierProvider<PaymentMethodsProvider>.value(
              value: PaymentMethodsProvider(),
            ),
            ChangeNotifierProvider<OrdersProvider>.value(
              value: OrdersProvider(),
            ),
            ChangeNotifierProvider<ProfileProvider>.value(value: profile),
          ],
          child: const GzApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining("You're offline — showing saved data"),
        findsOneWidget,
      );
      expect(
        find.text('No internet connection. Unable to load banner.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Retry').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Still offline. Please check your connection.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('address screen replaces offline map but keeps manual entry', (
      WidgetTester tester,
    ) async {
      await _useLargeScreen(tester);
      final ProfileProvider profile = await _signedInProfile();
      final ConnectivityService connectivity = _offlineConnectivity();
      final ProductsProvider catalog = ProductsProvider(
        repository: _FakeCatalogRepository(),
        connectivity: connectivity,
      );
      addTearDown(() {
        catalog.dispose();
        connectivity.dispose();
      });

      await tester.pumpWidget(
        _app(
          home: const DeliveryAddressScreen(),
          connectivity: connectivity,
          catalog: catalog,
          profile: profile,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          'No internet connection. Map preview unavailable',
        ),
        findsOneWidget,
      );
      expect(find.text('Enter address manually'), findsOneWidget);

      await tester.tap(find.text('Reload'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Still offline. Please check your connection.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
