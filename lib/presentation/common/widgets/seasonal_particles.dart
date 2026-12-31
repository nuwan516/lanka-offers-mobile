import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Pieces on screen for each effect at low, medium and high intensity.
const _counts = <String, List<int>>{
  'snow': [22, 40, 64],
  'sparkle': [9, 16, 26],
  'confetti': [30, 55, 85],
  'hearts': [7, 12, 18],
  'lanterns': [4, 6, 9],
};

const _confetti = [
  AppColors.brandRed,
  AppColors.brandYellow,
  AppColors.brandRedDark,
  Color(0xFFE85D04),
  Color(0xFFFFD95A),
];
const _lanterns = [AppColors.brandRed, Color(0xFFF5A318), Color(0xFFE85D04)];
const _snowEdge = Color(0x8C7896B2);

class _Particle {
  _Particle(this.depth, this.phase, this.speed);

  double x = 0, y = 0, size = 0, vx = 0, vy = 0, turn = 0;

  /// 0 is far away (small, slow, faint), 1 is close.
  final double depth;

  /// Where this piece is in its own sway, twinkle or tumble.
  double phase;
  final double speed;
  Color color = Colors.white;
}

/// Moves and draws one seasonal effect. Mirrors the web app's effects.
class SeasonalScene {
  SeasonalScene({
    required this.type,
    required String intensity,
    required this.size,
    math.Random? random,
  }) : _random = random ?? math.Random() {
    final level = const {'low': 0, 'high': 2}[intensity] ?? 1;
    final count = _counts[type]?[level] ?? 0;
    _particles = [for (var i = 0; i < count; i++) _spawn(first: true)];
    // After the opening burst, confetti thins out to a light fall.
    _keep = type == 'confetti' ? (count * 0.25).ceil() : count;
  }

  final String type;
  final Size size;
  final math.Random _random;
  late List<_Particle> _particles;
  late final int _keep;
  double _time = 0;

  int get count => _particles.length;

  double _between(double min, double max) =>
      min + _random.nextDouble() * (max - min);

  /// On the first fill pieces are spread out; later ones enter from the edge.
  _Particle _spawn({required bool first}) {
    final w = size.width, h = size.height;
    // Squared, so most pieces are far away and only a few pass close by.
    final depth = math.pow(_random.nextDouble(), 2).toDouble();
    final p =
        _Particle(depth, _random.nextDouble() * 2 * math.pi, _between(0.6, 1.4))
          ..x = _random.nextDouble() * w
          ..turn = _random.nextDouble() * 2 * math.pi;
    switch (type) {
      case 'sparkle':
        p
          ..size = 4 + depth * 10
          ..y = _random.nextDouble() * h
          ..vy = -4;
        if (!first) p.phase = 0;
      case 'confetti':
        p
          ..size = 5 + depth * 5
          ..color = _confetti[_random.nextInt(_confetti.length)];
        if (first) {
          // Opening burst, thrown from both sides of the screen.
          final left = _random.nextBool();
          p
            ..x = left ? -10 : w + 10
            ..y = h * _between(0.35, 0.6)
            ..vx = (left ? 1 : -1) * _between(0.15, 1.3) * w
            ..vy = -_between(260, 680);
        } else {
          p
            ..y = -20
            ..vy = 40;
        }
      case 'hearts':
        p
          ..size = 6 + depth * 13
          ..vy = -(22 + depth * 32)
          ..y = first ? _random.nextDouble() * h : h + 30
          ..color = depth > 0.35 ? AppColors.brandRed : const Color(0xFFF0879A);
      case 'lanterns':
        p
          ..size = 9 + depth * 12
          ..vy = -(9 + depth * 14)
          ..y = first ? _random.nextDouble() * h : h + 70
          ..color = _lanterns[_random.nextInt(_lanterns.length)];
      default:
        p
          ..size = 1.6 + depth * 8
          ..vy = 18 + depth * 46
          ..y = first ? _random.nextDouble() * h : -20;
    }
    return p;
  }

  void advance(double dt) {
    _time += dt;
    _particles.removeWhere((p) => !_move(p, dt));
    while (_particles.length < _keep) {
      _particles.add(_spawn(first: false));
    }
  }

  /// False once a piece has finished and should be replaced.
  bool _move(_Particle p, double dt) {
    final w = size.width, h = size.height;
    p.phase +=
        dt *
        p.speed *
        switch (type) {
          'confetti' => 6,
          'sparkle' => 1.6,
          _ => 1.2,
        };
    switch (type) {
      case 'confetti':
        // Air drag slows the throw, then the paper flutters down.
        p
          ..vx *= math.exp(-1.9 * dt)
          ..vy += (70 + p.depth * 50 - p.vy) * math.min(1, 1.7 * dt)
          ..turn += dt * p.speed * 1.5
          ..x += (p.vx + math.sin(p.phase * 0.4) * 26) * dt;
      case 'snow':
        // One slow breeze moves everything; close flakes catch more of it.
        final breeze = math.sin(_time * 0.17) * 16;
        p
          ..x +=
              (breeze * (0.3 + p.depth) +
                  math.sin(p.phase) * (6 + p.depth * 12)) *
              dt
          ..turn += dt * 0.3 * p.speed;
        if (p.x < -20) p.x = w + 20;
        if (p.x > w + 20) p.x = -20;
      case 'sparkle':
        break;
      default:
        p.x += math.sin(p.phase * 0.8) * 12 * dt;
    }
    p.y += p.vy * dt;
    return switch (type) {
      'sparkle' => p.phase < 2 * math.pi,
      'hearts' || 'lanterns' => p.y > -70,
      _ => p.y < h + 30,
    };
  }

  void paint(Canvas canvas) {
    for (final p in _particles) {
      canvas
        ..save()
        ..translate(p.x, p.y);
      switch (type) {
        case 'sparkle':
          _sparkle(canvas, p);
        case 'confetti':
          // Turning the paper over shows as its height shrinking and growing.
          canvas
            ..rotate(p.turn)
            ..scale(1, math.cos(p.phase))
            ..drawRect(
              Rect.fromCenter(
                center: Offset.zero,
                width: p.size,
                height: p.size * 1.6,
              ),
              Paint()..color = p.color,
            );
        case 'hearts':
          canvas.rotate(math.sin(p.phase) * 0.22);
          _heart(canvas, p);
        case 'lanterns':
          canvas.rotate(math.sin(p.phase) * 0.07);
          _lantern(canvas, p);
        default:
          _snow(canvas, p);
      }
      canvas.restore();
    }
  }

  // The cool edge keeps white snow visible on the light page as well.
  void _snow(Canvas canvas, _Particle p) {
    if (p.size < 5) {
      canvas
        ..drawCircle(
          Offset.zero,
          p.size * 0.62,
          Paint()..color = Colors.white.withValues(alpha: 0.6 + p.depth * 0.4),
        )
        ..drawCircle(
          Offset.zero,
          p.size * 0.62,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = _snowEdge,
        );
      return;
    }
    final flake = Path();
    for (var arm = 0; arm < 6; arm++) {
      final a = arm * math.pi / 3;
      Offset at(double r, double side) =>
          Offset(
            math.cos(a) * r - math.sin(a) * side,
            math.sin(a) * r + math.cos(a) * side,
          ) *
          p.size;
      flake
        ..moveTo(0, 0)
        ..lineTo(at(1, 0).dx, at(1, 0).dy)
        ..addPolygon([at(0.85, 0.25), at(0.58, 0), at(0.85, -0.25)], false);
    }
    canvas.rotate(p.turn);
    for (final (width, color) in const [
      (2.6, _snowEdge),
      (1.4, Colors.white),
    ]) {
      canvas.drawPath(
        flake,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color,
      );
    }
  }

  void _sparkle(Canvas canvas, _Particle p) {
    final glow = math.pow(math.max(0, math.sin(p.phase / 2)), 2).toDouble();
    final r = p.size * (0.4 + glow * 0.6);
    // Four-pointed star with curved sides.
    final star =
        Path()
          ..moveTo(0, -r)
          ..quadraticBezierTo(0, 0, r * 0.7, 0)
          ..quadraticBezierTo(0, 0, 0, r)
          ..quadraticBezierTo(0, 0, -r * 0.7, 0)
          ..quadraticBezierTo(0, 0, 0, -r);
    canvas
      ..drawCircle(
        Offset.zero,
        r * 0.9,
        Paint()..color = AppColors.brandYellow.withValues(alpha: 0.16 * glow),
      )
      ..drawPath(
        star,
        Paint()..color = const Color(0xFFF0B400).withValues(alpha: glow),
      )
      ..drawCircle(
        Offset.zero,
        r * 0.14,
        Paint()..color = const Color(0xFFFFF6CF).withValues(alpha: glow),
      );
  }

  void _heart(Canvas canvas, _Particle p) {
    final s = p.size;
    // Fades out towards the top of the screen.
    final alpha =
        (0.35 + p.depth * 0.45) * (p.y / (size.height * 0.35)).clamp(0.0, 1.0);
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, s * 0.85)
          ..cubicTo(-s * 1.3, 0, -s * 0.75, -s * 0.95, 0, -s * 0.35)
          ..cubicTo(s * 0.75, -s * 0.95, s * 1.3, 0, 0, s * 0.85),
        Paint()..color = p.color.withValues(alpha: alpha),
      )
      ..drawArc(
        Rect.fromCircle(center: Offset(-s * 0.38, -s * 0.22), radius: s * 0.24),
        math.pi,
        math.pi * 0.6,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(1, s * 0.1)
          ..color = Colors.white.withValues(alpha: alpha * 0.6),
      );
  }

  /// A Vesak kuduwa: a lit, faceted paper lantern with paper tails.
  void _lantern(Canvas canvas, _Particle p) {
    final s = p.size;
    final flicker =
        0.85 + math.sin(p.phase * 5) * 0.08 + math.sin(p.phase * 8.3) * 0.07;
    final halo = Rect.fromCircle(center: Offset.zero, radius: s * 2.1);
    canvas.drawRect(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFBE3C).withValues(alpha: 0.38 * flicker),
            const Color(0x00FFBE3C),
          ],
        ).createShader(halo),
    );

    // Paper tails trail behind the sway.
    final tail =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(1.5, s * 0.11)
          ..color = p.color;
    for (final x in const [-0.42, 0.0, 0.42]) {
      canvas.drawPath(
        Path()
          ..moveTo(x * s, s * 0.8)
          ..quadraticBezierTo(
            x * s + math.sin(p.phase - 1) * s * 0.22,
            s * 1.3,
            x * s + math.sin(p.phase - 2) * s * 0.3,
            s * 1.85,
          ),
        tail,
      );
    }

    final body =
        Path()..addPolygon([
          for (final (x, y) in const [
            (-0.42, -0.95),
            (0.42, -0.95),
            (0.95, -0.4),
            (0.95, 0.4),
            (0.42, 0.95),
            (-0.42, 0.95),
            (-0.95, 0.4),
            (-0.95, -0.4),
          ])
            Offset(x * s, y * s),
        ], true);
    final window =
        Path()..addPolygon([
          Offset(0, -s * 0.78),
          Offset(s * 0.72, 0),
          Offset(0, s * 0.78),
          Offset(-s * 0.72, 0),
        ], true);
    canvas
      ..drawPath(body, Paint()..color = p.color)
      ..drawPath(
        window,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF6CD).withValues(alpha: flicker.clamp(0, 1)),
              const Color(0x8CFFC446),
            ],
          ).createShader(
            Rect.fromCircle(center: Offset(0, s * 0.15), radius: s * 0.85),
          ),
      );
  }
}
