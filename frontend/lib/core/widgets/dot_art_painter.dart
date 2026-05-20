// FILE: lib/core/widgets/dot_art_painter.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A [CustomPainter] that draws an Aboriginal-inspired dot art decorative
/// pattern. Used as header/footer decoration throughout the app.
class DotArtPainter extends CustomPainter {
  const DotArtPainter({
    this.rowCount = 3,
    this.seed = 42,
  });

  final int rowCount;
  final int seed;

  static const List<Color> _palette = [
    AppColors.dotArtColor1,
    AppColors.dotArtColor2,
    AppColors.dotArtColor3,
    AppColors.dotArtColor4,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    const double dotRadius = 4.0;
    const double spacing = 14.0;

    final int cols = (size.width / spacing).floor();

    for (int row = 0; row < rowCount; row++) {
      for (int col = 0; col < cols; col++) {
        final double x = col * spacing + spacing / 2;
        final double y = row * spacing + spacing / 2;

        // Offset every other row for a honeycomb effect
        final double offsetX = (row % 2 == 0) ? 0 : spacing / 2;

        final color = _palette[random.nextInt(_palette.length)];
        final double radius = dotRadius * (0.6 + random.nextDouble() * 0.6);

        canvas.drawCircle(
          Offset(x + offsetX, y),
          radius,
          Paint()
            ..color = color.withOpacity(0.5 + random.nextDouble() * 0.5)
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant DotArtPainter oldDelegate) =>
      oldDelegate.rowCount != rowCount || oldDelegate.seed != seed;
}

/// Convenience widget wrapping the [DotArtPainter] in a fixed-height strip.
class DotArtStrip extends StatelessWidget {
  const DotArtStrip({
    super.key,
    this.height = 42,
    this.rowCount = 3,
    this.seed = 42,
  });

  final double height;
  final int rowCount;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: DotArtPainter(rowCount: rowCount, seed: seed),
      ),
    );
  }
}
