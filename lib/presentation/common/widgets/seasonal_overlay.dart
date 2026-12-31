import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/di/injection.dart';
import '../../../core/services/engagement_prompt_service.dart';
import '../../../domain/entities/consumer_banner.dart';
import 'seasonal_particles.dart';

/// Plays the seasonal effect chosen in the admin over the top of [child]. It
/// fades out as the page scrolls, so it never sits on top of the offers being
/// read. Never takes touches; off under reduced motion; stops while faded out
/// or when the app is in the background.
class SeasonalOverlay extends StatefulWidget {
  const SeasonalOverlay({
    super.key,
    required this.child,
    required this.tab,
    this.effect,
  });

  final Widget child;

  /// Open tab; 0 is Home, the only place a `homepage` effect plays.
  final int tab;

  /// Set by tests. When null, loads from the API.
  final SiteEffect? effect;

  @override
  State<SeasonalOverlay> createState() => _SeasonalOverlayState();
}

class _SeasonalOverlayState extends State<SeasonalOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_onTick);
  final _frame = ValueNotifier(0);
  final _opacity = ValueNotifier(1.0);
  SiteEffect _effect = SiteEffect.hidden;
  SeasonalScene? _scene;
  Duration _last = Duration.zero;
  bool _inFront = true;

  bool get _wanted =>
      _effect.shouldRender &&
      (_effect.scope == 'sitewide' || widget.tab == 0) &&
      !MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.effect != null) {
      _effect = widget.effect!;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final effect = await getIt<EngagementPromptService>().loadSiteEffect();
    if (!mounted) return;
    setState(() => _effect = effect);
    _sync();
  }

  void _sync() {
    final play = _wanted && _inFront && _opacity.value > 0;
    if (play && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!play && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _scene?.advance(dt.clamp(0, 0.05));
    _frame.value++;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical) {
      _opacity.value = (1 -
              n.metrics.pixels / (n.metrics.viewportDimension * 0.7))
          .clamp(0.0, 1.0);
      _sync();
    }
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inFront = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant SeasonalOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab == widget.tab) return;
    // Each tab opens at its top.
    _opacity.value = 1;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _frame.dispose();
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
      if (_wanted)
        IgnorePointer(
          child: LayoutBuilder(
            builder: (context, box) {
              if (_scene?.size != box.biggest ||
                  _scene?.type != _effect.effectType) {
                _scene = SeasonalScene(
                  type: _effect.effectType,
                  intensity: _effect.intensity,
                  size: box.biggest,
                );
              }
              return ValueListenableBuilder(
                valueListenable: _opacity,
                builder:
                    (_, opacity, scene) =>
                        Opacity(opacity: opacity, child: scene),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ScenePainter(_scene!, _frame),
                    size: Size.infinite,
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, Listenable frame) : super(repaint: frame);

  final SeasonalScene scene;

  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas);

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.scene != scene;
}
