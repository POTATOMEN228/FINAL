import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/favorites_provider.dart';
import 'providers/addresses_provider.dart';
import 'providers/orders_provider.dart';
import 'providers/payment_methods_provider.dart';
import 'providers/products_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/reviews_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/cart_provider.dart';

class GzApp extends StatefulWidget {
  const GzApp({super.key});

  @override
  State<GzApp> createState() => _GzAppState();
}

class _GzAppState extends State<GzApp> {
  GoRouter? _router;
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Show the cached catalog instantly, then refresh from the live API.
      context.read<ProductsProvider>().load(force: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_router != null) {
      return;
    }
    // The router listens to ProfileProvider, so the auth gate reacts to
    // sign in / guest / sign out without rebuilding the router itself.
    _router = buildRouter(auth: context.read<ProfileProvider>());
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    try {
      final Uri? initial = await _appLinks.getInitialLink();
      if (initial != null) {
        _handleLink(initial);
      }
      _linkSubscription = _appLinks.uriLinkStream.listen(
        _handleLink,
        onError: (Object error) => debugPrint('Deep link error: $error'),
      );
    } on Object catch (error) {
      debugPrint('Deep link init failed: $error');
    }
  }

  void _handleLink(Uri uri) {
    final String? location = resolveDeepLink(uri);
    if (location != null) {
      _router?.go(location);
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeProvider theme = context.watch<ThemeProvider>();

    return MaterialApp.router(
      title: 'GZ — tools for artists',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: theme.themeMode,
      locale: const Locale('en', 'US'),
      supportedLocales: const <Locale>[Locale('en', 'US')],
      routerConfig: _router,
    );
  }
}

/// Providers are created once and live for the whole session.
List<SingleChildWidget> buildProviders({
  required bool isDark,
  AuthStatus initialAuth = AuthStatus.unknown,
}) {
  return <SingleChildWidget>[
    ChangeNotifierProvider<ThemeProvider>(
      create: (_) => ThemeProvider(isDark: isDark),
    ),
    ChangeNotifierProvider<ProductsProvider>(
      create: (_) => ProductsProvider(),
    ),
    ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
    ChangeNotifierProvider<FavoritesProvider>(
      create: (_) => FavoritesProvider(),
    ),
    ChangeNotifierProvider<OrdersProvider>(create: (_) => OrdersProvider()),
    ChangeNotifierProvider<AddressesProvider>(
      create: (_) => AddressesProvider(),
    ),
    ChangeNotifierProvider<PaymentMethodsProvider>(
      create: (_) => PaymentMethodsProvider(),
    ),
    ChangeNotifierProvider<ReviewsProvider>(create: (_) => ReviewsProvider()),
    ChangeNotifierProvider<ProfileProvider>(
      create: (_) => ProfileProvider(initialStatus: initialAuth),
    ),
  ];
}
