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
import '../../widgets/state_views.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.initialCategory});

  final String? initialCategory;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ProductsProvider catalog = context.read<ProductsProvider>();
      if (widget.initialCategory != null) {
        catalog.setCategory(ProductCategory.fromSlug(widget.initialCategory));
      }
      catalog.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ProductsProvider catalog = context.watch<ProductsProvider>();
    final ConnectivityService connectivity = context.watch<ConnectivityService>();

    return Scaffold(
      appBar: const GzAppBar(),
      drawer: const GzDrawer(),
      body: Column(
        children: <Widget>[
          const _CatalogBanner(),
          _FilterBar(catalog: catalog),
          Expanded(child: _buildBody(catalog, connectivity)),
        ],
      ),
    );
  }

  Widget _buildBody(ProductsProvider catalog, ConnectivityService connectivity) {
    final bool offline = connectivity.isOffline;
    void retry() {
      retryOnlineContent(context, reload: catalog.retry);
    }

    if (offline && !catalog.hasData) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: OfflinePlaceholderCard(
            message: 'No internet connection. Unable to load products.',
            onRetry: retry,
          ),
        ),
      );
    }
    if (catalog.status == CatalogStatus.loading && !catalog.hasData) {
      return const LoadingView();
    }
    if (catalog.status == CatalogStatus.error && !catalog.hasData) {
      return ErrorView(
        message: catalog.errorMessage ?? 'Check your connection.',
        onRetry: retry,
      );
    }
    final List<Product> products = catalog.visibleProducts;
    if (products.isEmpty) {
      return EmptyView(
        icon: Icons.search_off_rounded,
        title: 'Nothing found',
        message: catalog.hasActiveFilters
            ? 'Try changing the filters or your search query.'
            : 'The catalog is empty.',
        actionLabel: catalog.hasActiveFilters ? 'Reset filters' : null,
        onAction: catalog.hasActiveFilters ? catalog.clearFilters : null,
      );
    }

    final bool showSavedNotice =
        offline || catalog.fromCache || catalog.errorMessage != null;
    final Widget list = RefreshIndicator(
      onRefresh: () => retryOnlineContent(context, reload: catalog.retry),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (BuildContext context, int index) =>
            ProductCard(product: products[index]),
      ),
    );
    if (!showSavedNotice) {
      return list;
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: OfflineNotice(
            message: offline
                ? "You're offline. Showing saved catalog data."
                : "Couldn't refresh the catalog. Showing saved data.",
            onRetry: retry,
          ),
        ),
        Expanded(child: list),
      ],
    );
  }
}

class _CatalogBanner extends StatelessWidget {
  const _CatalogBanner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      width: double.infinity,
      child: Image.asset(
        'assets/images/catalog_banner.png',
        fit: BoxFit.cover,
        alignment: Alignment.center,
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.catalog});

  final ProductsProvider catalog;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: <Widget>[
          OutlinedButton(
            onPressed: () => _openFilters(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              side: BorderSide(color: theme.colorScheme.onSurface, width: 1.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Row(
              children: <Widget>[
                Text(
                  'FILTERS',
                  style: AppTextStyles.button.copyWith(
                    fontFamily: 'Urbanist',
                    fontSize: 13,
                    color: theme.colorScheme.onSurface,
                    letterSpacing: 0.4,
                  ),
                ),
                if (catalog.activeFilterCount > 0) ...<Widget>[
                  const SizedBox(width: 6),
                  _Counter(value: catalog.activeFilterCount),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => _FiltersSheet(catalog: catalog),
    );
  }
}

class _FiltersSheet extends StatelessWidget {
  const _FiltersSheet({required this.catalog});

  final ProductsProvider catalog;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Text('FILTERS', style: AppTextStyles.h2(context)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Brand', style: AppTextStyles.h2(context).copyWith(fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: catalog.brands.map((String brand) {
                final bool selected = catalog.brand == brand;
                return ChoiceChip(
                  label: Text(brand),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => catalog.setBrand(brand),
                  selectedColor: AppColors.primary,
                  labelStyle: AppTextStyles.caption.copyWith(
                    color: selected ? Colors.white : null,
                  ),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 20),
            Text('Type', style: AppTextStyles.h2(context).copyWith(fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProductCategory.values.map((ProductCategory category) {
                final bool selected = catalog.category == category;
                return ChoiceChip(
                  label: Text(category.label),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => catalog.setCategory(category),
                  selectedColor: AppColors.primary,
                  labelStyle: AppTextStyles.caption.copyWith(
                    color: selected ? Colors.white : null,
                  ),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 26),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: catalog.clearFilters,
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Show'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Entry point used by the search screen results.
void openProduct(BuildContext context, Product product) {
  context.push(Routes.product(product.id));
}
