import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../screens/cart/cart_screen.dart';
import '../../screens/catalog/catalog_screen.dart';
import '../../screens/checkout/checkout_screen.dart';
import '../../screens/favorites/favorites_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/orders/orders_screen.dart';
import '../../screens/product/gallery_screen.dart';
import '../../screens/product/product_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/reviews/reviews_screen.dart';
import '../../screens/search/search_screen.dart';
import '../../screens/settings/settings_screen.dart';
import 'routes.dart';

/// App navigation. Uses `GoRouter` so every screen is addressable by URL —
/// which is also what makes the `gz://product/:id` deep link work.
GoRouter buildRouter() {
  return GoRouter(
    initialLocation: Routes.home,
    routes: <RouteBase>[
      GoRoute(
        path: Routes.home,
        name: 'home',
        builder: (BuildContext context, GoRouterState state) =>
            const HomeScreen(),
      ),
      GoRoute(
        path: Routes.catalog,
        name: 'catalog',
        builder: (BuildContext context, GoRouterState state) => CatalogScreen(
          initialCategory: state.uri.queryParameters['category'],
        ),
      ),
      GoRoute(
        path: Routes.search,
        name: 'search',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            const CustomTransitionPage<void>(
              child: SearchScreen(),
              transitionsBuilder: _fade,
            ),
      ),
      GoRoute(
        path: Routes.cart,
        name: 'cart',
        builder: (BuildContext context, GoRouterState state) =>
            const CartScreen(),
      ),
      GoRoute(
        path: Routes.checkout,
        name: 'checkout',
        builder: (BuildContext context, GoRouterState state) =>
            const CheckoutScreen(),
      ),
      GoRoute(
        path: Routes.profile,
        name: 'profile',
        builder: (BuildContext context, GoRouterState state) =>
            const ProfileScreen(),
      ),
      GoRoute(
        path: Routes.favorites,
        name: 'favorites',
        builder: (BuildContext context, GoRouterState state) =>
            const FavoritesScreen(),
      ),
      GoRoute(
        path: Routes.orders,
        name: 'orders',
        builder: (BuildContext context, GoRouterState state) =>
            const OrdersScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        name: 'settings',
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
      ),
      GoRoute(
        path: Routes.reviews,
        name: 'reviews',
        builder: (BuildContext context, GoRouterState state) =>
            const ReviewsScreen(),
      ),
      GoRoute(
        path: '/product/:id',
        name: 'product',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            CustomTransitionPage<void>(
              key: state.pageKey,
              child: ProductScreen(productId: state.pathParameters['id']!),
              transitionsBuilder: _sharedAxis,
            ),
        routes: <RouteBase>[
          GoRoute(
            path: 'reviews',
            name: 'productReviews',
            builder: (BuildContext context, GoRouterState state) =>
                ReviewsScreen(productId: state.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: '/gallery/:id',
        name: 'gallery',
        pageBuilder: (BuildContext context, GoRouterState state) =>
            CustomTransitionPage<void>(
              key: state.pageKey,
              fullscreenDialog: true,
              child: GalleryScreen(productId: state.pathParameters['id']!),
              transitionsBuilder: _fade,
            ),
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const _NotFoundScreen(),
  );
}

Widget _fade(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return FadeTransition(opacity: animation, child: child);
}

Widget _sharedAxis(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final Animation<Offset> offset = Tween<Offset>(
    begin: const Offset(0.08, 0),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
  return FadeTransition(
    opacity: animation,
    child: SlideTransition(position: offset, child: child),
  );
}

/// Turns `gz://product/12` (and `https://gz.store/product/12`) into a
/// location the router understands.
String? resolveDeepLink(Uri uri) {
  final bool isAppScheme = uri.scheme == 'gz';
  final bool isWeb =
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      (uri.host == 'gz.store' || uri.host == 'gz.shop');
  if (!isAppScheme && !isWeb) {
    return null;
  }

  final List<String> segments = <String>[
    if (uri.host.isNotEmpty && uri.host != 'gz.store' && uri.host != 'gz.shop')
      uri.host,
    ...uri.pathSegments.where((String e) => e.isNotEmpty),
  ];

  if (segments.isEmpty) {
    return Routes.home;
  }
  if (segments.first == 'product' && segments.length > 1) {
    return Routes.product(segments[1]);
  }
  switch (segments.first) {
    case 'cart':
      return Routes.cart;
    case 'catalog':
      return Routes.catalog;
    case 'profile':
      return Routes.profile;
    case 'favorites':
      return Routes.favorites;
    case 'search':
      return Routes.search;
  }
  return null;
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.explore_off_rounded, size: 56),
            const SizedBox(height: 12),
            const Text('Страница не найдена'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go(Routes.home),
              child: const Text('На главную'),
            ),
          ],
        ),
      ),
    );
  }
}
