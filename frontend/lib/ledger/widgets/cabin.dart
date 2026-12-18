import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/pressable.dart';
import '../../guildhall/widgets/sketch.dart';
import '../theme/ledger_theme.dart';

/// The hero's cabin: a wall of logs that scrolls with the page, lit warm
/// by a candle and falling off into shadow at the edges.
class CabinScaffold extends StatefulWidget {
  const CabinScaffold({super.key, required this.body});

  final Widget body;

  @override
  State<CabinScaffold> createState() => _CabinScaffoldState();
}

class _CabinScaffoldState extends State<CabinScaffold> {
  final _scrolled = ValueNotifier<double>(0);

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) _scrolled.value = n.metrics.pixels;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: CabinColors.woodDeep,
        body: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.5,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(child: CustomPaint(painter: _LogWallPainter(_scrolled))),
              ),
              const Positioned.fill(child: _Candlelight()),
              SafeArea(
                bottom: false,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                  child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.body),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logs laid one on another, each its own shade of brown, with grain, the odd
/// knot, and a dark seam between them. They move with the page.
class _LogWallPainter extends CustomPainter {
  _LogWallPainter(this.scroll) : super(repaint: scroll);

  final ValueListenable<double> scroll;

  static const _log = 56.0;
  static final _grain = <int, _LogGrain>{};

  @override
  void paint(Canvas canvas, Size size) {
    final offset = scroll.value;
    final first = (offset / _log).floor();
    final last = ((offset + size.height) / _log).ceil();
    for (var i = first; i <= last; i++) {
      final top = i * _log - offset;
      _paintLog(canvas, Rect.fromLTWH(0, top, size.width, _log), i);
    }
  }

  void _paintLog(Canvas canvas, Rect r, int index) {
    final grain = _grain.putIfAbsent(index & 0xff, () => _LogGrain(index & 0xff));
    final tone = grain.tone;
    final base = Color.lerp(CabinColors.woodDeep, CabinColors.wood, tone)!;
    final lit = Color.lerp(CabinColors.wood, CabinColors.woodLight, tone)!;
    final body = Rect.fromLTRB(r.left, r.top + 2, r.right, r.bottom - 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(10)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lit, base, Color.lerp(base, CabinColors.woodDark, 0.55)!],
          stops: const [0.08, 0.55, 1],
        ).createShader(body),
    );

    canvas.save();
    canvas.translate(0, r.top);
    final width = r.width;
    canvas.scale(width / _LogGrain.span, 1);
    canvas.drawPath(grain.lines, Sketch.pen(CabinColors.grain, 1.1)..strokeWidth = 1.1);
    canvas.restore();

    canvas.save();
    canvas.translate(0, r.top);
    for (final knot in grain.knots) {
      final c = Offset(knot.dx * width, knot.dy);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 16, height: 9),
        Paint()..color = CabinColors.woodDark.withValues(alpha: 0.55),
      );
      canvas.drawOval(Rect.fromCenter(center: c, width: 26, height: 14), Sketch.pen(CabinColors.grain, 1.1));
    }
    canvas.restore();

    // The seam, and the soft light along the top of the next log down.
    canvas.drawLine(Offset(r.left, r.bottom), Offset(r.right, r.bottom), Sketch.pen(CabinColors.seam, 3.2));
    canvas.drawLine(
      Offset(r.left, r.top + 3.5),
      Offset(r.right, r.top + 3.5),
      Sketch.pen(CabinColors.woodGlow.withValues(alpha: 0.35), 1.2),
    );
  }

  @override
  bool shouldRepaint(_LogWallPainter old) => old.scroll != scroll;
}

class _LogGrain {
  _LogGrain(int seed) {
    final pen = Random(seed * 7919 + 13);
    tone = 0.25 + pen.nextDouble() * 0.6;
    lines = Path();
    final count = 3 + pen.nextInt(3);
    for (var i = 0; i < count; i++) {
      var x = pen.nextDouble() * span * 0.5 - 40;
      final y = 12 + pen.nextDouble() * 32;
      final end = x + 120 + pen.nextDouble() * 260;
      lines.moveTo(x, y);
      while (x < end) {
        x += 18;
        lines.lineTo(x, y + sin(x / 23 + i) * 1.6);
      }
    }
    knots = [if (pen.nextDouble() < 0.4) Offset(0.1 + pen.nextDouble() * 0.8, 20 + pen.nextDouble() * 16)];
  }

  /// The grain is laid out across this width, then stretched to the screen.
  static const span = 400.0;

  late final double tone;
  late final Path lines;
  late final List<Offset> knots;
}

/// The candle's light: warm toward the top, where it stands, and gone at the
/// edges of the room. It breathes a little unless motion is calmed.
class _Candlelight extends StatefulWidget {
  const _Candlelight();

  @override
  State<_Candlelight> createState() => _CandlelightState();
}

class _CandlelightState extends State<_Candlelight> with SingleTickerProviderStateMixin {
  late final AnimationController _flicker = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context) || !TickerMode.valuesOf(context).enabled;
    if (still) {
      _flicker.stop();
    } else if (!_flicker.isAnimating) {
      _flicker.repeat();
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _flicker,
              builder: (context, _) {
                final glow = 0.3 + 0.05 * candleFlicker(_flicker.value);
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.15, -0.55),
                      radius: 1.05,
                      colors: [
                        CabinColors.glow.withValues(alpha: glow),
                        CabinColors.glow.withValues(alpha: glow * 0.35),
                        CabinColors.glow.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                );
              },
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.3),
                  radius: 1.25,
                  colors: [CabinColors.seam.withValues(alpha: 0), CabinColors.seam.withValues(alpha: 0.62)],
                  stops: const [0.5, 1],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A flame's unsteadiness over one turn of [t], from -1 to 1.
double candleFlicker(double t) {
  final a = 2 * pi * t;
  return sin(a * 3) * 0.45 + sin(a * 7 + 1) * 0.35 + sin(a * 13 + 2) * 0.2;
}

/// A candle in a brass dish, its flame swaying.
class Candle extends StatefulWidget {
  const Candle({super.key, this.height = 64});

  final double height;

  @override
  State<Candle> createState() => _CandleState();
}

class _CandleState extends State<Candle> with SingleTickerProviderStateMixin {
  late final AnimationController _flame = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.valuesOf(context).enabled) {
      _flame.stop();
    } else if (!_flame.isAnimating) {
      _flame.repeat();
    }
  }

  @override
  void dispose() {
    _flame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.height * 0.72,
          height: widget.height,
          child: CustomPaint(painter: _CandlePainter(_flame)),
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter(this.flame) : super(repaint: flame);

  final Animation<double> flame;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final ink = Sketch.pen(GuildColors.ink, max(1.6, h * 0.028));
    final f = candleFlicker(flame.value);

    // The halo.
    final flameBase = Offset(cx, h * 0.36);
    canvas.drawCircle(
      flameBase.translate(0, -h * 0.08),
      h * (0.42 + 0.02 * f),
      Paint()
        ..shader = RadialGradient(
          colors: [CabinColors.glow.withValues(alpha: 0.55), CabinColors.glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: flameBase.translate(0, -h * 0.08), radius: h * 0.42)),
    );

    // The dish.
    final dish = Rect.fromCenter(center: Offset(cx, h * 0.9), width: w * 0.96, height: h * 0.14);
    canvas.drawOval(dish.shift(const Offset(1.5, 2)), Paint()..color = GuildShadow.color);
    canvas.drawOval(
      dish,
      Paint()
        ..shader = const LinearGradient(
          colors: [CabinColors.brassLight, CabinColors.brass, CabinColors.brassDeep],
        ).createShader(dish),
    );
    canvas.drawOval(dish, ink);

    // The wax, with a drip.
    final body = Rect.fromLTRB(cx - w * 0.2, h * 0.42, cx + w * 0.2, h * 0.88);
    final wax = Path()
      ..moveTo(body.left, body.bottom)
      ..lineTo(body.left, body.top + 3)
      ..quadraticBezierTo(cx, body.top - 3, body.right, body.top + 3)
      ..lineTo(body.right, body.bottom)
      ..close();
    canvas.drawPath(
      wax,
      Paint()..shader = const LinearGradient(colors: [CabinColors.wax, CabinColors.waxShade]).createShader(body),
    );
    final drip = Path()
      ..moveTo(body.left + body.width * 0.18, body.top + 2)
      ..lineTo(body.left + body.width * 0.18, body.top + body.height * 0.36)
      ..arcToPoint(
        Offset(body.left + body.width * 0.42, body.top + body.height * 0.36),
        radius: const Radius.circular(4),
      )
      ..lineTo(body.left + body.width * 0.42, body.top + 2);
    canvas.drawPath(drip, Paint()..color = CabinColors.wax);
    canvas.drawPath(drip, Sketch.pen(CabinColors.waxShade, 1));
    canvas.drawPath(wax, ink);

    // The wick and the flame.
    canvas.drawLine(Offset(cx, body.top), Offset(cx, body.top - h * 0.04), Sketch.pen(GuildColors.ink, 1.6));
    final sway = f * w * 0.05;
    final tall = h * (0.3 + 0.025 * f);
    final tip = Offset(cx + sway, flameBase.dy - tall);
    final flamePath = Path()
      ..moveTo(cx, body.top - h * 0.01)
      ..quadraticBezierTo(cx - w * 0.2, flameBase.dy - tall * 0.3, tip.dx, tip.dy)
      ..quadraticBezierTo(cx + w * 0.2, flameBase.dy - tall * 0.3, cx, body.top - h * 0.01)
      ..close();
    final bounds = flamePath.getBounds();
    canvas.drawPath(
      flamePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [CabinColors.flameDeep, CabinColors.flame, Color(0xFFFFF6DA)],
          stops: [0, 0.45, 1],
        ).createShader(bounds),
    );
    canvas.drawPath(flamePath, Sketch.pen(CabinColors.flameDeep, 1.2));
  }

  @override
  bool shouldRepaint(_CandlePainter old) => old.flame != flame;
}

/// A round brass button with a dark wooden face, for small actions on the wall.
class BrassButton extends StatelessWidget {
  const BrassButton({super.key, required this.semanticLabel, required this.onTap, required this.child, this.size = 52});

  final String semanticLabel;
  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GuildPressable(
      semanticLabel: semanticLabel,
      haptic: true,
      pressedScale: 0.92,
      onTap: onTap,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: const _BrassRingPainter(),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _BrassRingPainter extends CustomPainter {
  const _BrassRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    canvas.drawCircle(c + GuildShadow.box, r, Paint()..color = CabinColors.seam.withValues(alpha: 0.6));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CabinColors.brassLight, CabinColors.brass, CabinColors.brassDeep],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(c, r * 0.78, Paint()..color = CabinColors.woodDeep);
    canvas.drawCircle(c, r * 0.78, Sketch.pen(GuildColors.ink, 1.4));
    canvas.drawCircle(c, r, Sketch.pen(GuildColors.ink, 1.8));
  }

  @override
  bool shouldRepaint(_BrassRingPainter old) => false;
}

/// A nail head, as a photo or a shelf hangs from.
void paintNail(Canvas canvas, Offset at, {double radius = 4}) {
  canvas.drawCircle(at + const Offset(1, 1.5), radius, Paint()..color = CabinColors.seam.withValues(alpha: 0.7));
  canvas.drawCircle(
    at,
    radius,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.4, -0.4),
        colors: [CabinColors.brassLight, CabinColors.brassDeep],
      ).createShader(Rect.fromCircle(center: at, radius: radius)),
  );
  canvas.drawCircle(at, radius, Sketch.pen(GuildColors.ink, 1.2));
}

/// A wooden peg sticking out of the wall, seen end on.
void paintPeg(Canvas canvas, Offset at, {double radius = 8}) {
  canvas.drawCircle(at + const Offset(2, 3), radius, Paint()..color = CabinColors.seam.withValues(alpha: 0.6));
  canvas.drawCircle(
    at,
    radius,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        colors: [CabinColors.pine, CabinColors.pineDeep],
      ).createShader(Rect.fromCircle(center: at, radius: radius)),
  );
  canvas.drawCircle(at, radius * 0.45, Sketch.pen(CabinColors.pineDeep, 1));
  canvas.drawCircle(at, radius, Sketch.pen(GuildColors.ink, 1.6));
}
