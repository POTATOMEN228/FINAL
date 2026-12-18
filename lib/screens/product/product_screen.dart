import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/auth_guard.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/offline_feedback.dart';
import '../../core/utils/share_text.dart';
import '../../models/product.dart';
import '../../models/review.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/reviews_provider.dart';
import '../../services/connectivity_service.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/offline_views.dart';
import '../../widgets/product_card.dart';
import '../../widgets/product_image.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/review_composer.dart';
import '../../widgets/state_views.dart';

/// Opens the composer and confirms a saved review with a snackbar.
Future<void> _openReviewComposer(
  BuildContext context,
  Product product,
) async {
  final bool saved = await showReviewComposer(context, product);
  if (saved && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Review published')),
      );
  }
}

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.productId});

  final String productId;

  static const List<String> _extraPhotos = <String>[
    'p_tablet',
    'p_pen',
    'p_cable',
    'p_nibs',
    'p_box',
    'p_guide',
    'p_warranty',
  ];

  List<String> _photosFor(Product product) => <String>[
    if (product.image.isNotEmpty) product.image,
    ..._extraPhotos.where((String e) => e != product.image),
  ];

  @override
  Widget build(BuildContext context) {
    final ProductsProvider catalog = context.watch<ProductsProvider>();
    final ReviewsProvider userReviews = context.watch<ReviewsProvider>();
    final ConnectivityService connectivity = context.watch<ConnectivityService>();
    final Product? product = catalog.byId(productId);

    if (product == null) {
      final bool offline = connectivity.isOffline;
      return Scaffold(
        appBar: const GzAppBar(),
        body: offline && !catalog.hasData
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: OfflinePlaceholderCard(
                    message:
                        'No internet connection. Unable to load this product.',
                    onRetry: () => retryOnlineContent(
                      context,
                      reload: catalog.retry,
                    ),
                  ),
                ),
              )
            : EmptyView(
                icon: Icons.inventory_2_outlined,
                title: 'Product not found',
                message: catalog.isLoading
                    ? 'The catalog is still loading…'
                    : 'This listing may no longer be available.',
                actionLabel: catalog.isLoading ? null : 'Browse catalog',
                onAction: () => context.go(Routes.catalog),
              ),
      );
    }

    final List<String> photos = _photosFor(product);
    final ProfileProvider profile = context.watch<ProfileProvider>();
    final List<Review> reviews = userReviews.forProduct(product.id);
    final bool signedIn = profile.isSignedIn;
    final bool isFavorite = context.select<FavoritesProvider, bool>(
      (FavoritesProvider f) => f.isFavorite(product.id),
    );

    return Scaffold(
      appBar: const GzAppBar(),
      body: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          _Breadcrumbs(title: product.title),
          Stack(
            children: <Widget>[
              _GalleryMosaic(
                photos: photos,
                heroTag: 'product-image-${product.id}',
                onOpen: () => context.push(Routes.gallery(product.id)),
              ),
              // Anyone — guest or signed in — can share a listing.
              Positioned(
                left: 14,
                top: 14,
                child: _ShareButton(product: product),
              ),
              Positioned(
                right: 14,
                top: 14,
                child: GestureDetector(
                  onTap: () {
                    final bool added =
                        context.read<FavoritesProvider>().toggle(product);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(milliseconds: 1200),
                          content: Text(
                            added
                                ? 'Added to wishlist'
                                : 'Removed from wishlist',
                          ),
                        ),
                      );
                  },
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 28,
                    color: isFavorite
                        ? AppColors.accentRed
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  product.title,
                  style: AppTextStyles.h1(context).copyWith(fontSize: 22),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    RatingStars(rating: product.rating, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      '${product.rating.toStringAsFixed(1)}/5',
                      style: AppTextStyles.body.copyWith(fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () =>
                      context.push(Routes.productReviews(product.id)),
                  child: Text.rich(
                    TextSpan(
                      children: <TextSpan>[
                        TextSpan(
                          text:
                              '${formatInteger(reviews.length)} ${reviews.length == 1 ? 'review' : 'reviews'}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const TextSpan(text: ', '),
                        TextSpan(
                          text: '${formatInteger(product.soldCount)} sold',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    style: AppTextStyles.body.copyWith(fontSize: 14),
                  ),
                ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _openReviewComposer(context, product),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 34),
                    ),
                    icon: const Icon(
                      Icons.rate_review_outlined,
                      size: 18,
                    ),
                    label: Text(
                      signedIn ? 'Write a review' : 'Sign in to write a review',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.primary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ...product.specs.map(
                  (String spec) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: Icon(
                            Icons.diamond,
                            size: 9,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            spec,
                            style: AppTextStyles.body.copyWith(
                              fontSize: 14.5,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(3, (int index) {
                    return Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == 0
                            ? AppColors.primary
                            : AppColors.primary.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 18),
                _PriceCard(product: product),
                const SizedBox(height: 26),
                Text(
                  'Similar listings',
                  style: AppTextStyles.h2(context).copyWith(fontSize: 16),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: catalog.similarTo(product).length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int index) {
                return ProductGridCard(
                  product: catalog.similarTo(product)[index],
                  width: 150,
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              product.description,
              style: AppTextStyles.body.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 26),
          _ProductReviewsSection(product: product),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

/// Opens the native share sheet with the product's name, price and link.
/// Guests can use it too: sharing never asks for an account. If the platform
/// cannot show a share sheet, the link is copied to the clipboard instead.
class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.product});

  final Product product;

  Future<void> _share(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String link = productShareUrl(product.id);
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    try {
      final ShareResult result = await SharePlus.instance.share(
        ShareParams(
          text: productShareText(product),
          subject: product.title,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (result.status == ShareResultStatus.unavailable) {
        await _copyLink(messenger, link);
      }
    } catch (_) {
      await _copyLink(messenger, link);
    }
  }

  Future<void> _copyLink(ScaffoldMessengerState messenger, String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          duration: Duration(milliseconds: 1600),
          content: Text('Link copied to clipboard'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Share',
      child: GestureDetector(
        onTap: () => _share(context),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 8,
              ),
            ],
          ),
          child: const Icon(
            Icons.share,
            size: 16,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _ProductReviewsSection extends StatelessWidget {
  const _ProductReviewsSection({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<Review> reviews = context
        .watch<ReviewsProvider>()
        .forProduct(product.id);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Reviews',
                  style: AppTextStyles.h2(context).copyWith(fontSize: 18),
                ),
              ),
              TextButton(
                onPressed: () => _openReviewComposer(context, product),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 34),
                ),
                child: Text(
                  reviews.isEmpty ? 'Write the first review' : 'Write a review',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          if (reviews.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'No reviews yet. Be the first to share your experience with '
                'this product.',
                style: AppTextStyles.body.copyWith(
                  fontSize: 13.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...reviews.take(2).map(
              (Review review) => _ProductReviewTile(review: review),
            ),
          if (reviews.length > 2)
            Center(
              child: TextButton(
                onPressed: () =>
                    context.push(Routes.productReviews(product.id)),
                child: Text('View all ${reviews.length} reviews'),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductReviewTile extends StatelessWidget {
  const _ProductReviewTile({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              RatingStars(rating: review.rating.toDouble(), size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  review.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                review.date,
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            review.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Row(
        children: <Widget>[
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(
              Icons.keyboard_return_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Home / Tablets / ${title.toLowerCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryMosaic extends StatelessWidget {
  const _GalleryMosaic({
    required this.photos,
    required this.heroTag,
    required this.onOpen,
  });

  final List<String> photos;
  final String heroTag;
  final VoidCallback onOpen;

  static const List<String> _fallback = <String>[
    'p_tablet',
    'p_pen',
    'p_cable',
    'p_nibs',
    'p_box',
    'p_guide',
    'p_warranty',
  ];

  @override
  Widget build(BuildContext context) {
    final List<String> all = photos.isEmpty ? _fallback : photos;
    final List<String> top = all.take(4).toList();
    final List<String> bottom = all.skip(4).take(3).toList();
    while (bottom.length < 3) {
      bottom.add(_fallback[bottom.length + 4]);
    }

    return SizedBox(
      height: 238,
      child: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              Expanded(
                flex: 4,
                child: Row(
                  children: top
                      .map(
                        (String name) => Expanded(
                          child: _MosaicTile(
                            name: name,
                            onTap: onOpen,
                            heroTag: name == all.first ? heroTag : null,
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              Expanded(
                flex: 5,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: _MosaicTile(
                        name: bottom[0],
                        onTap: onOpen,
                      ),
                    ),
                    Expanded(
                      child: _MosaicTile(
                        name: bottom[1],
                        onTap: onOpen,
                      ),
                    ),
                    Expanded(
                      child: _MosaicTile(
                        name: bottom[2],
                        onTap: onOpen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, -0.08),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    _MosaicArrow(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: onOpen,
                    ),
                    _MosaicArrow(
                      icon: Icons.arrow_forward_ios_rounded,
                      onTap: onOpen,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: onOpen,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.grey.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '1/${all.length}',
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MosaicTile extends StatelessWidget {
  const _MosaicTile({required this.name, required this.onTap, this.heroTag});

  final String name;
  final VoidCallback onTap;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final Widget image = Padding(
      padding: const EdgeInsets.all(4),
      child: ProductImage(
        asset: 'assets/images/$name.png',
        fit: BoxFit.contain,
      ),
    );
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: SizedBox.expand(
          child: heroTag == null
              ? image
              : Hero(tag: heroTag!, child: image),
        ),
      ),
    );
  }
}

class _MosaicArrow extends StatelessWidget {
  const _MosaicArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
            ),
          ],
        ),
        child: Icon(icon, size: 13, color: AppColors.textPrimary),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            formatTenge(product.price),
            style: AppTextStyles.price.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 2),
          Text(
            'Price per item',
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _ActionButton(
                  label: 'Buy now',
                  background: AppColors.accentGreen,
                  onTap: () async {
                    // Guests may fill the cart; only checkout is gated.
                    context.read<CartProvider>().add(product);
                    if (context.read<ProfileProvider>().isSignedIn) {
                      context.push(Routes.checkout);
                      return;
                    }
                    await ensureSignedIn(context, next: Routes.checkout);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  label: 'Add to cart',
                  background: AppColors.accentOrange,
                  onTap: () {
                    context.read<CartProvider>().add(product);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(milliseconds: 1600),
                          content: Text('${product.title} added to cart'),
                        ),
                      );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.background,
    required this.onTap,
  });

  final String label;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.button.copyWith(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
