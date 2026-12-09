import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatters.dart';

/// Price with an optional struck-through old price and discount chip.
class PriceText extends StatelessWidget {
  const PriceText({
    super.key,
    required this.price,
    this.oldPrice,
    this.fontSize = 22,
    this.color,
    this.showDiscount = false,
  });

  final double price;
  final double? oldPrice;
  final double fontSize;
  final Color? color;
  final bool showDiscount;

  @override
  Widget build(BuildContext context) {
    final bool hasOld = oldPrice != null && oldPrice! > price;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 2,
      children: <Widget>[
        Text(
          formatTenge(price),
          style: AppTextStyles.price.copyWith(
            fontSize: fontSize,
            color: color ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
        if (hasOld)
          Text(
            formatTenge(oldPrice!),
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: fontSize * 0.62,
              color: AppColors.textMuted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        if (hasOld && showDiscount)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.accentRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '-${((oldPrice! - price) / oldPrice! * 100).round()}%',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.accentRed,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
