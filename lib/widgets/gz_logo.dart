import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';

/// The GZ wordmark: indigo "G", coral "Z", exactly like the mockup.
class GzLogo extends StatelessWidget {
  const GzLogo({super.key, this.fontSize = 30});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'GZ',
      child: RichText(
        text: TextSpan(
          style: AppTextStyles.logo.copyWith(fontSize: fontSize),
          children: const <TextSpan>[
            TextSpan(
              text: 'G',
              style: TextStyle(color: AppColors.primary),
            ),
            TextSpan(
              text: 'Z',
              style: TextStyle(color: AppColors.accentRed),
            ),
          ],
        ),
      ),
    );
  }
}
