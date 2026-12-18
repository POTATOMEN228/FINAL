import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/offline_feedback.dart';
import '../../models/product.dart';
import '../../providers/products_provider.dart';
import '../../services/connectivity_service.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/gz_drawer.dart';
import '../../widgets/offline_views.dart';
import '../../widgets/product_card.dart';
import '../../widgets/product_image.dart';
import '../../widgets/section_title.dart';
import '../../widgets/state_views.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductsProvider>().load();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ProductsProvider catalog = context.watch<ProductsProvider>();
    final ConnectivityService connectivity = context.watch<ConnectivityService>();
    final bool offline = connectivity.isOffline;
    void retryCatalog() {
      retryOnlineContent(context, reload: catalog.retry);
    }

    return Scaffold(
      appBar: const GzAppBar(),
      drawer: const GzDrawer(),
      body: RefreshIndicator(
        onRefresh: () => retryOnlineContent(context, reload: catalog.retry),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: <Widget>[
            const _SearchHero(),
            _HeroCarousel(
              controller: _pageController,
              page: _page,
              onPageChanged: (int index) => setState(() => _page = index),
              products: catalog.featured,
              offline: offline,
              loading:
                  connectivity.isChecking ||
                  (catalog.status == CatalogStatus.loading &&
                      catalog.featured.isEmpty),
              hasError: catalog.status == CatalogStatus.error,
              onRetry: retryCatalog,
            ),
            const SizedBox(height: 12),
            _Categories(),
            const SizedBox(height: 26),
            if (offline && !catalog.hasData)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OfflinePlaceholderCard(
                  message:
                      'No internet connection. Unable to load products.',
                  onRetry: retryCatalog,
                ),
              )
            else if (catalog.status == CatalogStatus.loading &&
                !catalog.hasData)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: LoadingView(message: 'Loading products…'),
              )
            else if (catalog.status == CatalogStatus.error &&
                !catalog.hasData)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: offline
                    ? OfflinePlaceholderCard(
                        message:
                            'No internet connection. Unable to load products.',
                        onRetry: retryCatalog,
                      )
                    : ErrorView(
                        message:
                            catalog.errorMessage ?? 'Check your connection.',
                        onRetry: retryCatalog,
                      ),
              )
            else ...<Widget>[
              if (offline)
                OfflineNotice(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  message: "You're offline. Showing saved catalog data.",
                  onRetry: retryCatalog,
                )
              else if (catalog.fromCache || catalog.errorMessage != null)
                OfflineNotice(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  message:
                      "Couldn't refresh the catalog. Showing saved data.",
                  onRetry: retryCatalog,
                ),
              SectionTitle(
                title: 'Popular products',
                actionLabel: 'All',
                onAction: () => context.push(Routes.catalog),
              ),
              SizedBox(
                height: 236,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: catalog.visibleProducts.take(8).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (BuildContext context, int index) {
                    final Product product =
                        catalog.visibleProducts.take(8).elementAt(index);
                    return ProductGridCard(product: product, width: 168);
                  },
                ),
              ),
              const SizedBox(height: 28),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchHero extends StatelessWidget {
  const _SearchHero();

  static const String _searchPlaceholder = 'Search...';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 3),
      child: Column(
        children: <Widget>[
          Text(
            'Find your creative tool',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              fontSize: 17,
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'PALLET',
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 34,
              fontWeight: FontWeight.w300,
              letterSpacing: 4,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 28),
          _SearchField(
            hint: _searchPlaceholder,
            onTap: () => context.push(Routes.search),
          ),
          const SizedBox(height: 22),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.hint, this.onTap});

  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Text(
                  hint,
                  style: AppTextStyles.body.copyWith(
                    color: theme.colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.55),
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: AppColors.textMuted.withValues(alpha: 0.45),
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(24),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                'Search',
                style: AppTextStyles.button.copyWith(
                  fontSize: 14,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCarousel extends StatelessWidget {
  const _HeroCarousel({
    required this.controller,
    required this.page,
    required this.onPageChanged,
    required this.products,
    required this.offline,
    required this.loading,
    required this.hasError,
    required this.onRetry,
  });

  final PageController controller;
  final int page;
  final ValueChanged<int> onPageChanged;
  final List<Product> products;
  final bool offline;
  final bool loading;
  final bool hasError;
  final VoidCallback onRetry;

  static const List<String> _taglines = <String>[
    'Create your\nmasterpiece',
    'Draw without\nlimits',
    'Your studio,\nanywhere',
  ];

  @override
  Widget build(BuildContext context) {
    if (offline) {
      return OfflinePlaceholderCard(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        message: 'No internet connection. Unable to load banner.',
        onRetry: onRetry,
      );
    }
    if (products.isEmpty) {
      if (loading) {
        return const ContentLoadingCard(
          message: 'Loading promo…',
          margin: EdgeInsets.fromLTRB(20, 0, 20, 8),
        );
      }
      return OfflinePlaceholderCard(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        message: hasError
            ? 'Unable to load banner. Check your connection and try again.'
            : 'Banner is unavailable right now.',
        onRetry: onRetry,
      );
    }
    return Column(
      children: <Widget>[
        SizedBox(
          height: 380,
          child: PageView.builder(
            controller: controller,
            itemCount: products.length,
            onPageChanged: onPageChanged,
            itemBuilder: (BuildContext context, int index) {
              final Product product = products[index];
              return _HeroSlide(
                product: product,
                tagline: _taglines[index % _taglines.length],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(products.length, (int index) {
            final bool active = index == page;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 3,
              width: active ? 34 : 26,
              color: active
                  ? AppColors.textMuted
                  : AppColors.textMuted.withValues(alpha: 0.35),
            );
          }),
        ),
      ],
    );
  }
}

class _HeroSlide extends StatelessWidget {
  const _HeroSlide({required this.product, required this.tagline});

  final Product product;
  final String tagline;

  @override
  Widget build(BuildContext context) {
    final List<String> lines = tagline.split('\n');
    return GestureDetector(
      onTap: () => context.push(Routes.product(product.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    product.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h2(context).copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      const _SpecBadge(
                        value: '8',
                        label: 'Efficient\nShortcut Keys',
                      ),
                      Container(
                        height: 36,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        child: const VerticalDivider(width: 1),
                      ),
                      const _SpecBadge(
                        value: '12", 5080',
                        label: 'lines/inch',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    bottom: 62,
                    child: Hero(
                      tag: 'hero-carousel-${product.id}',
                      child: ProductImage(
                        asset: productImagePath(product),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          lines.first,
                          style: AppTextStyles.display.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        if (lines.length > 1)
                          Text(
                            lines.last,
                            style: AppTextStyles.display.copyWith(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentRed,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecBadge extends StatelessWidget {
  const _SpecBadge({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RichText(
          text: TextSpan(
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
            children: <InlineSpan>[
              TextSpan(
                text: '$value ',
                style: const TextStyle(color: AppColors.accentRed),
              ),
              TextSpan(
                text: label.split('\n').first,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (label.contains('\n'))
          Text(
            label.split('\n').last,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _Categories extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: _CategoryTile(
              image: 'cat_holder',
              label: 'Holders',
              width: 150,
              onTap: () => _open(context, ProductCategory.accessories),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 24),
              child: _CategoryTile(
                image: 'cat_stylus',
                label: 'Stylus',
                width: 116,
                onTap: () => _open(context, ProductCategory.stylus),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _CategoryTile(
              image: 'cat_tablet',
              label: 'Tablets',
              width: 168,
              onTap: () => _open(context, ProductCategory.tablets),
            ),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => context.push(Routes.catalog),
            child: const Text('View full catalog'),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, ProductCategory category) {
    context.push('${Routes.catalog}?category=${category.slug}');
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.image,
    required this.label,
    required this.width,
    required this.onTap,
  });

  final String image;
  final String label;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: <Widget>[
          SizedBox(
            width: width,
            height: width * 0.78,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: ProductImage(
                asset: 'assets/images/$image.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTextStyles.body.copyWith(
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}
