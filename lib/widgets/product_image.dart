import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Product photos are transparent cut-outs with no baked-in canvas, so they
/// can sit on any surface. A blurred silhouette acts as the drop shadow: dark
/// in the light theme and a soft light halo in the dark theme, which keeps
/// black products visible against the dark background.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.asset,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.semanticLabel,
    this.shadow = true,
  });

  final String asset;
  final BoxFit fit;
  final Alignment alignment;
  final String? semanticLabel;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final Widget image = Image.asset(
      asset,
      fit: fit,
      alignment: alignment,
      semanticLabel: semanticLabel,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );

    if (!shadow) {
      return image;
    }

    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color shadowColor = theme.colorScheme.onSurface.withValues(
      alpha: isDark ? 0.22 : 0.26,
    );

    return Stack(
      fit: StackFit.passthrough,
      alignment: alignment,
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: isDark ? 14 : 9,
              sigmaY: isDark ? 14 : 9,
            ),
            child: Transform.translate(
              offset: isDark ? Offset.zero : const Offset(0, 4),
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(shadowColor, BlendMode.srcIn),
                child: Image.asset(
                  asset,
                  fit: fit,
                  alignment: alignment,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
        image,
      ],
    );
  }
}
