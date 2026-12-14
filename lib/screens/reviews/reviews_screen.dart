import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/product.dart';
import '../../models/review.dart';
import '../../providers/products_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/reviews_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/product_image.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/review_composer.dart';
import '../../widgets/state_views.dart';

/// Product reviews when [productId] is set; the signed-in shopper's own
/// review history when it is not (Profile → Reviews).
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, this.productId});

  final String? productId;

  @override
  Widget build(BuildContext context) {
    final String? id = productId;
    if (id == null) {
      return const _MyReviewsView();
    }
    return _ProductReviewsView(productId: id);
  }
}

class _ProductReviewsView extends StatelessWidget {
  const _ProductReviewsView({required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final Product? product = context.watch<ProductsProvider>().byId(productId);
    final ProfileProvider profile = context.watch<ProfileProvider>();
    final List<Review> reviews = context.watch<ReviewsProvider>().forProduct(
      productId,
    );
    final bool signedIn = profile.isSignedIn;

    return Scaffold(
      appBar: const GzAppBar(),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              children: <Widget>[
                Text(
                  'Reviews',
                  style: AppTextStyles.display.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product?.title ?? 'Product reviews',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  '${reviews.length} ${reviews.length == 1 ? 'review' : 'reviews'}',
                  style: AppTextStyles.caption,
                ),
                if (product != null) ...<Widget>[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _writeReview(context, product),
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: Text(
                      signedIn ? 'Write a review' : 'Sign in to write a review',
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: reviews.isEmpty
                ? EmptyView(
                    icon: Icons.rate_review_outlined,
                    title: 'No reviews yet',
                    message: signedIn
                        ? 'Be the first to review this product.'
                        : 'Sign in to write the first review for this product.',
                    actionLabel: product == null
                        ? null
                        : signedIn
                        ? 'Write a review'
                        : 'Sign in to write a review',
                    onAction: product == null
                        ? null
                        : () => _writeReview(context, product),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: reviews.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (BuildContext context, int index) =>
                        _ReviewCard(review: reviews[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _writeReview(BuildContext context, Product product) async {
    final bool saved = await showReviewComposer(context, product);
    if (saved && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Review published')));
    }
  }
}

class _MyReviewsView extends StatelessWidget {
  const _MyReviewsView();

  @override
  Widget build(BuildContext context) {
    final ProfileProvider profile = context.watch<ProfileProvider>();
    final ReviewsProvider reviews = context.watch<ReviewsProvider>();
    final List<Review> mine = reviews.byUser(profile.profile.accountId);

    if (!profile.isSignedIn) {
      return Scaffold(
        appBar: const GzAppBar(showCart: false, title: 'My reviews'),
        body: EmptyView(
          icon: Icons.rate_review_outlined,
          title: 'Sign in to see your reviews',
          message: 'Reviews you write are saved to your account.',
          actionLabel: 'Sign in',
          onAction: () => context.push(Routes.signInWith(next: Routes.reviews)),
        ),
      );
    }

    return Scaffold(
      appBar: const GzAppBar(showCart: false, title: 'My reviews'),
      body: mine.isEmpty
          ? EmptyView(
              icon: Icons.rate_review_outlined,
              title: 'No reviews yet',
              message: 'Reviews you write under a product will appear here.',
              actionLabel: 'Browse catalog',
              onAction: () => context.go(Routes.catalog),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              itemCount: mine.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      'Reviews you wrote — tap one to open its product.',
                      style: AppTextStyles.caption,
                    ),
                  );
                }
                return _MyReviewCard(review: mine[index - 1]);
              },
            ),
    );
  }
}

class _MyReviewCard extends StatelessWidget {
  const _MyReviewCard({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: review.productId.isEmpty
            ? null
            : () => context.push(Routes.product(review.productId)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 76,
                      height: 76,
                      child: ProductImage(
                        asset: 'assets/images/${review.productImage}.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          review.productTitle.isEmpty
                              ? 'Product'
                              : review.productTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        RatingStars(rating: review.rating.toDouble(), size: 16),
                        const SizedBox(height: 2),
                        Text(
                          review.date,
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Text(
                review.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              if (review.photos.isNotEmpty ||
                  review.photoPaths.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                _ReviewPhotos(review: review, size: 64),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatefulWidget {
  const _ReviewCard({required this.review});

  final Review review;

  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final Review review = widget.review;
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipOval(child: _ReviewAvatar(review: review)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    RatingStars(rating: review.rating.toDouble(), size: 18),
                    const SizedBox(height: 4),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      children: <Widget>[
                        Text(
                          review.author,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 19,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Text(
                          review.date,
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Text(
            review.text,
            maxLines: _expanded ? null : 3,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontSize: 13.5, height: 1.45),
          ),
          if (_needsReadMore(review.text))
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 28),
                ),
                child: Text(
                  _expanded ? 'Show less' : 'Read more',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          if (review.photos.isNotEmpty ||
              review.photoPaths.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            _ReviewPhotos(review: review),
          ],
        ],
      ),
    );
  }

  /// Short reviews should not show a "Read more" control that does nothing.
  bool _needsReadMore(String text) => text.length > 140;
}

/// Horizontally scrollable thumbnails for a review: bundled sample photos
/// first, then the shopper's own uploads.
class _ReviewPhotos extends StatelessWidget {
  const _ReviewPhotos({required this.review, this.size = 76});

  final Review review;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int assetCount = review.photos.length;
    final int count = assetCount + review.photoPaths.length;
    if (count == 0) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final Widget child = index < assetCount
              ? ProductImage(
                  asset: 'assets/images/${review.photos[index]}.png',
                  fit: BoxFit.contain,
                )
              : Image.file(
                  File(review.photoPaths[index - assetCount]),
                  fit: BoxFit.cover,
                  errorBuilder:
                      (BuildContext context, Object error, StackTrace? stack) =>
                          ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                );
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: size, height: size, child: child),
          );
        },
      ),
    );
  }
}

class _ReviewAvatar extends StatelessWidget {
  const _ReviewAvatar({required this.review});

  final Review review;

  static const double _size = 62;

  @override
  Widget build(BuildContext context) {
    final Widget fallback = Image.asset(
      'assets/images/${review.avatar}.png',
      width: _size,
      height: _size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Image.asset(
        'assets/images/avatar_default.png',
        width: _size,
        height: _size,
        fit: BoxFit.cover,
      ),
    );

    if (review.avatarPath.isEmpty) {
      return fallback;
    }
    return Image.file(
      File(review.avatarPath),
      width: _size,
      height: _size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
