import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/product.dart';
import '../../providers/products_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/gz_drawer.dart';
import '../../widgets/product_card.dart';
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

    return Scaffold(
      appBar: const GzAppBar(),
      drawer: const GzDrawer(),
      body: RefreshIndicator(
        onRefresh: () => catalog.retry(),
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
            ),
            const SizedBox(height: 12),
            _Categories(),
            const SizedBox(height: 26),
            if (catalog.status == CatalogStatus.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: LoadingView(message: 'Загружаем товары…'),
              )
            else if (catalog.status == CatalogStatus.error)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ErrorView(
                  message: catalog.errorMessage ?? 'Проверьте соединение.',
                  onRetry: catalog.retry,
                ),
              )
            else ...<Widget>[
              SectionTitle(
                title: 'Популярные товары',
                actionLabel: 'Все',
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

  static const String _searchPlaceholder = 'Поиск...';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 3),
      child: Column(
        children: <Widget>[
          Text(
            'Найди свой инструмент творчества',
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
                'Найти',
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
  });

  final PageController controller;
  final int page;
  final ValueChanged<int> onPageChanged;
  final List<Product> products;

  static const List<String> _taglines = <String>[
    'Create your\nmasterpiece',
    'Draw without\nlimits',
    'Your studio,\nanywhere',
  ];

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const SizedBox(height: 430);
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
                      child: Image.asset(
                        productImagePath(product),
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
            child: const Text('Смотреть весь каталог'),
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
          Container(
            width: width,
            height: width * 0.78,
            decoration: BoxDecoration(
              color: AppColors.imageSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/$image.png',
              fit: BoxFit.contain,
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
