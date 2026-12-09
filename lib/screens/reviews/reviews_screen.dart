import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/review.dart';
import '../../providers/products_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/state_views.dart';

/// "Отзывы" — the customer review feed.
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, this.productId});

  final String? productId;

  @override
  Widget build(BuildContext context) {
    final ProductsProvider catalog = context.watch<ProductsProvider>();
    final List<Review> reviews = catalog.reviews;

    return Scaffold(
      appBar: const GzAppBar(),
      body: reviews.isEmpty
          ? const EmptyView(
              icon: Icons.rate_review_outlined,
              title: 'Отзывов пока нет',
              message: 'Станьте первым, кто оценит этот товар.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              itemCount: reviews.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (BuildContext context, int index) {
                if (index == 0) {
                  return const _ReviewsHeader();
                }
                return _ReviewCard(review: reviews[index - 1]);
              },
            ),
    );
  }
}

class _ReviewsHeader extends StatelessWidget {
  const _ReviewsHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        children: <Widget>[
          Text(
            'Отзывы',
            style: AppTextStyles.display.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Реальные покупки, проверенные магазином',
            style: AppTextStyles.caption,
          ),
        ],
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
              ClipOval(
                child: Image.asset(
                  'assets/images/${review.avatar}.png',
                  width: 62,
                  height: 62,
                  fit: BoxFit.cover,
                ),
              ),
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
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 28),
              ),
              child: Text(
                _expanded ? 'Свернуть' : 'Читать дальше',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.primary,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          if (review.photos.isNotEmpty)
            SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/${review.photos[index]}.png',
                    width: 76,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
