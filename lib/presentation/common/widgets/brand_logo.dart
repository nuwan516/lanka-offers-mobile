import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Logo option 2: red/yellow split discount tag with white "L" and sparkle.
///
/// Prefer [BrandLogo.asset] when the PNG is available; [BrandLogo.painted]
/// is a crisp vector fallback for splash/header at any size.
class BrandLogo extends StatelessWidget {
  /// In-app mark uses the vector painter (logo option 2) for crisp edges.
  /// Pass [useAsset] for splash / launcher-adjacent surfaces that want the PNG/JPG.
  const BrandLogo({
    super.key,
    this.size = 40,
    this.useAsset = false,
  });

  final double size;

  /// When true, loads [assetPath] (logo option 2 raster).
  final bool useAsset;

  const BrandLogo.painted({super.key, this.size = 40}) : useAsset = false;

  const BrandLogo.asset({super.key, this.size = 40}) : useAsset = true;

  static const assetPath = 'assets/icons/lanka-offers-logo.jpg';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Lanka Offers',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child:
            useAsset
                ? Image.asset(
                  assetPath,
                  width: size,
                  height: size,
                  filterQuality: FilterQuality.high,
                  errorBuilder:
                      (_, __, ___) => CustomPaint(
                        size: Size.square(size),
                        painter: const _Logo2Painter(),
                      ),
                )
                : const CustomPaint(painter: _Logo2Painter()),
      ),
    );
  }
}

/// Vector recreation of logo option 2 (split tag + L + sparkle).
class _Logo2Painter extends CustomPainter {
  const _Logo2Painter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = s / 2;
    final cy = s / 2;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(-0.18);
    canvas.translate(-cx, -cy);

    final tagRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: s * 0.78, height: s * 0.78),
      Radius.circular(s * 0.14),
    );

    // Red base
    canvas.drawRRect(tagRect, Paint()..color = AppColors.brandRed);

    // Yellow diagonal lower-right wedge
    final yellowPath =
        Path()
          ..moveTo(cx - s * 0.05, cy + s * 0.39)
          ..lineTo(cx + s * 0.39, cy - s * 0.05)
          ..lineTo(cx + s * 0.39, cy + s * 0.39)
          ..close();
    canvas.save();
    canvas.clipRRect(tagRect);
    canvas.drawPath(yellowPath, Paint()..color = AppColors.brandYellow);
    canvas.restore();

    // Hang-hole
    canvas.drawCircle(
      Offset(cx, cy - s * 0.26),
      s * 0.055,
      Paint()..color = Colors.white,
    );

    // Letter L
    final letter =
        TextPainter(
          text: TextSpan(
            text: 'L',
            style: TextStyle(
              color: Colors.white,
              fontSize: s * 0.42,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    letter.paint(
      canvas,
      Offset(cx - letter.width * 0.42, cy - letter.height * 0.35),
    );

    // Four-point sparkle in yellow corner
    _drawSparkle(
      canvas,
      Offset(cx + s * 0.22, cy + s * 0.22),
      s * 0.09,
      Paint()..color = Colors.white,
    );

    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    // Vertical diamond
    path.moveTo(c.dx, c.dy - r);
    path.lineTo(c.dx + r * 0.28, c.dy);
    path.lineTo(c.dx, c.dy + r);
    path.lineTo(c.dx - r * 0.28, c.dy);
    path.close();
    // Horizontal diamond
    path.moveTo(c.dx - r, c.dy);
    path.lineTo(c.dx, c.dy - r * 0.28);
    path.lineTo(c.dx + r, c.dy);
    path.lineTo(c.dx, c.dy + r * 0.28);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
