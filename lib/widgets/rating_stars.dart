import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Row of five stars with half-star support.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 16,
    this.color = AppColors.accentOrange,
  });

  final double rating;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (int index) {
        final double value = rating - index;
        final IconData icon;
        if (value >= 0.75) {
          icon = Icons.star_rounded;
        } else if (value >= 0.25) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(icon, size: size, color: color);
      }),
    );
  }
}
