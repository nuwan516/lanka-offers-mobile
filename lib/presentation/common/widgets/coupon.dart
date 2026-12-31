import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Gold voucher with a notch punched in each side, for a discount or badge.
class CouponTicket extends StatelessWidget {
  const CouponTicket(this.label, {super.key, this.fontSize = 18});

  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _TicketClipper(),
    child: Container(
      color: AppColors.brandYellow,
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 0.9,
        vertical: fontSize * 0.3,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.onYellow,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.25,
        ),
      ),
    ),
  );
}

class _TicketClipper extends CustomClipper<Path> {
  const _TicketClipper();

  @override
  Path getClip(Size size) {
    final notch = size.height * 0.17;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addArc(
        Rect.fromCircle(center: Offset(0, size.height / 2), radius: notch),
        -math.pi / 2,
        math.pi,
      )
      ..addArc(
        Rect.fromCircle(
          center: Offset(size.width, size.height / 2),
          radius: notch,
        ),
        math.pi / 2,
        math.pi,
      );
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// The banner's coloured copy panel: faint rings, and a perforated right edge
/// that bites into the picture beside it.
class CouponPanelPainter extends CustomPainter {
  const CouponPanelPainter(this.color);

  static const double bite = 6;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.width - bite;
    final fill = Paint()..color = color;
    canvas.drawRect(Rect.fromLTRB(0, 0, edge, size.height), fill);
    final count = (size.height / (bite * 3.2)).round();
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(
        Offset(edge, size.height * (i + 0.5) / count),
        bite,
        fill,
      );
    }
    canvas.clipRect(Rect.fromLTRB(0, 0, edge, size.height));
    final ring =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: 0.06);
    for (var r = 36.0; r < size.width + size.height; r += 36) {
      canvas.drawCircle(Offset(0, size.height), r, ring);
    }
  }

  @override
  bool shouldRepaint(covariant CouponPanelPainter old) => old.color != color;
}

/// Drawn stand-in for a campaign without a picture: a fan of bank cards on gold.
class CardsArtwork extends StatelessWidget {
  const CardsArtwork({super.key});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _CardsPainter(), size: Size.infinite);
}

class _CardsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(AppColors.brandYellow, BlendMode.src);
    final ring =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFE0AE00);
    for (var r = 30.0; r < size.longestSide; r += 24) {
      canvas.drawCircle(Offset(size.width / 2, size.height), r, ring);
    }
    final w = math.min(size.width * 0.62, size.height * 0.75);
    final card = Rect.fromCenter(
      center: Offset(0, -w * 0.85),
      width: w,
      height: w * 0.63,
    );
    for (final (turn, color) in const [
      (-0.28, AppColors.onYellow),
      (-0.07, Color(0xFFFFFAF7)),
      (0.16, AppColors.brandRed),
    ]) {
      canvas
        ..save()
        ..translate(size.width / 2, size.height / 2 + w * 0.85)
        ..rotate(turn)
        ..drawRRect(
          RRect.fromRectAndRadius(card, Radius.circular(w * 0.06)),
          Paint()..color = color,
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              card.left + w * 0.1,
              card.top + w * 0.13,
              w * 0.15,
              w * 0.11,
            ),
            Radius.circular(w * 0.02),
          ),
          Paint()..color = AppColors.brandYellow,
        );
      final line =
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w * 0.035
            ..color = (color == const Color(0xFFFFFAF7)
                    ? AppColors.brandRed
                    : Colors.white)
                .withValues(alpha: 0.75);
      for (final (y, length) in const [(0.41, 0.5), (0.5, 0.28)]) {
        canvas.drawLine(
          Offset(card.left + w * 0.11, card.top + w * y),
          Offset(card.left + w * (0.11 + length), card.top + w * y),
          line,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
