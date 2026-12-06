import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/di/injection.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../domain/entities/consumer_banner.dart';

const _particleCounts = <String, int>{'low': 28, 'medium': 52, 'high': 84};

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.r,
    required this.vx,
    required this.vy,
    required this.a,
    required this.hue,
  });

  double x;
  double y;
  double r;
  double vx;
  double vy;
  double a;
  double hue;
}

/// Ambient seasonal overlay (snow / hearts / …) driven by public site-effects.
/// Non-interactive; respects reduced-motion and pauses when the app is backgrounded.
class SeasonalOverlay extends StatefulWidget {
  const SeasonalOverlay({super.key, this.effect});

  /// Optional override for tests / previews. When null, loads from the API.
  final SiteEffect? effect;

  @override
  State<SeasonalOverlay> createState() => _SeasonalOverlayState();
}

class _SeasonalOverlayState extends State<SeasonalOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  SiteEffect _effect = SiteEffect.hidden;
  late final Ticker _ticker;
  final math.Random _rng = math.Random();
  List<_Particle> _particles = const [];
  Size _size = Size.zero;
  bool _appVisible = true;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    if (widget.effect != null) {
      _effect = widget.effect!;
      _maybeStart();
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final effect = await getIt<EngagementPromptService>().loadSiteEffect();
    if (!mounted) return;
    setState(() => _effect = effect);
    _maybeStart();
  }

  void _maybeStart() {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations == true;
    if (!_effect.shouldRender || reduceMotion || !_appVisible) {
      _ticker.stop();
      return;
    }
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _seed(Size size) {
    final count = _particleCounts[_effect.intensity] ?? 52;
    final rising =
        _effect.effectType == 'lanterns' || _effect.effectType == 'hearts';
    _particles = List.generate(count, (_) {
      final type = _effect.effectType;
      return _Particle(
        x: _rng.nextDouble() * size.width,
        y: _rng.nextDouble() * size.height,
        r:
            type == 'snow'
                ? 1.2 + _rng.nextDouble() * 2.4
                : type == 'lanterns'
                ? 3 + _rng.nextDouble() * 5
                : 1.5 + _rng.nextDouble() * 2.8,
        vx: (_rng.nextDouble() - 0.5) * (type == 'confetti' ? 1.4 : 0.45),
        vy:
            rising
                ? -(0.25 + _rng.nextDouble() * 0.55)
                : 0.35 + _rng.nextDouble() * (type == 'snow' ? 1.1 : 0.9),
        a: 0.35 + _rng.nextDouble() * 0.45,
        hue:
            type == 'hearts'
                ? 340 + _rng.nextDouble() * 25
                : type == 'lanterns'
                ? 35 + _rng.nextDouble() * 40
                : type == 'confetti'
                ? _rng.nextDouble() * 360
                : type == 'sparkle'
                ? 45 + _rng.nextDouble() * 20
                : 200,
      );
    });
  }

  void _onTick(Duration elapsed) {
    if (!_appVisible || _size == Size.zero || _particles.isEmpty) return;
    final dt =
        _lastTick == Duration.zero
            ? 1.0
            : (elapsed - _lastTick).inMilliseconds / 16.0;
    _lastTick = elapsed;
    final w = _size.width;
    final h = _size.height;
    final type = _effect.effectType;
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (type == 'snow') p.x += math.sin(p.y * 0.02) * 0.35 * dt;
      if (p.y > h + 10) {
        p.y = -10;
        p.x = _rng.nextDouble() * w;
      } else if (p.y < -20) {
        p.y = h + 10;
        p.x = _rng.nextDouble() * w;
      }
      if (p.x < -20) p.x = w + 10;
      if (p.x > w + 20) p.x = -10;
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appVisible = state == AppLifecycleState.resumed;
    if (_appVisible) {
      _maybeStart();
    } else {
      _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeStart();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_effect.shouldRender || reduceMotion) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          if (size != _size && size.width > 0 && size.height > 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _size = size;
                _seed(size);
              });
              _maybeStart();
            });
          }
          return CustomPaint(
            size: size,
            painter: _SeasonalPainter(
              particles: _particles,
              effectType: _effect.effectType,
            ),
          );
        },
      ),
    );
  }
}

class _SeasonalPainter extends CustomPainter {
  _SeasonalPainter({required this.particles, required this.effectType});

  final List<_Particle> particles;
  final String effectType;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final paint =
          Paint()
            ..style = PaintingStyle.fill
            ..color = _colorFor(p).withValues(alpha: p.a);

      switch (effectType) {
        case 'hearts':
          _drawHeart(canvas, p, paint);
        case 'confetti':
          canvas.drawRect(
            Rect.fromLTWH(p.x, p.y, p.r * 1.8, p.r * 0.9),
            paint,
          );
        case 'sparkle':
          canvas.drawCircle(Offset(p.x, p.y), p.r * 0.7, paint);
          final stroke =
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 0.8
                ..color = paint.color;
          canvas.drawLine(
            Offset(p.x - p.r * 2, p.y),
            Offset(p.x + p.r * 2, p.y),
            stroke,
          );
          canvas.drawLine(
            Offset(p.x, p.y - p.r * 2),
            Offset(p.x, p.y + p.r * 2),
            stroke,
          );
        case 'lanterns':
          canvas.drawCircle(Offset(p.x, p.y), p.r * 1.4, paint);
        default:
          canvas.drawCircle(Offset(p.x, p.y), p.r, paint);
      }
    }
  }

  Color _colorFor(_Particle p) {
    switch (effectType) {
      case 'hearts':
        return HSLColor.fromAHSL(1, p.hue, 0.75, 0.62).toColor();
      case 'lanterns':
        return HSLColor.fromAHSL(1, p.hue, 0.9, 0.65).toColor();
      case 'confetti':
        return HSLColor.fromAHSL(1, p.hue, 0.85, 0.58).toColor();
      case 'sparkle':
        return HSLColor.fromAHSL(1, p.hue, 0.9, 0.75).toColor();
      default:
        return Colors.white;
    }
  }

  void _drawHeart(Canvas canvas, _Particle p, Paint paint) {
    final s = p.r * 1.6;
    final path =
        Path()
          ..moveTo(p.x, p.y + s * 0.3)
          ..cubicTo(p.x, p.y, p.x - s, p.y, p.x - s, p.y + s * 0.35)
          ..cubicTo(
            p.x - s,
            p.y + s * 0.8,
            p.x,
            p.y + s * 1.05,
            p.x,
            p.y + s * 1.35,
          )
          ..cubicTo(
            p.x,
            p.y + s * 1.05,
            p.x + s,
            p.y + s * 0.8,
            p.x + s,
            p.y + s * 0.35,
          )
          ..cubicTo(p.x + s, p.y, p.x, p.y, p.x, p.y + s * 0.3)
          ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SeasonalPainter oldDelegate) => true;
}
