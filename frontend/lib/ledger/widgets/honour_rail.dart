import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/pressable.dart';
import '../../guildhall/widgets/sketch.dart';
import '../data/honours.dart';
import '../theme/ledger_theme.dart';
import 'cabin.dart';
import 'medallion.dart';

/// A pine rail on the cabin wall with a peg for each honour, the medals
/// hanging from them on cords. They swing a little when first hung.
class HonourRail extends StatelessWidget {
  const HonourRail({
    super.key,
    required this.honours,
    required this.onTap,
    this.columns = 3,
    this.showCount = true,
    this.swingDelay = 0,
  });

  final List<Honour> honours;
  final ValueChanged<Honour> onTap;
  final int columns;

  /// Writes "7 / 10" under an honour that is not yet complete.
  final bool showCount;

  /// Holds the swing back, so rails further down start a little later.
  final int swingDelay;

  static const _rail = 22.0;
  static const _cord = 20.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final column = constraints.maxWidth / columns;
        final medal = (column * 0.66).clamp(56.0, 92.0);
        return Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: _rail,
              child: CustomPaint(painter: _RailPainter()),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < columns; i++)
                  SizedBox(
                    width: column,
                    child: i < honours.length
                        ? _Hanging(
                            honour: honours[i],
                            medal: medal,
                            index: i + swingDelay,
                            showCount: showCount,
                            onTap: () => onTap(honours[i]),
                          )
                        : null,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Hanging extends StatelessWidget {
  const _Hanging({
    required this.honour,
    required this.medal,
    required this.index,
    required this.showCount,
    required this.onTap,
  });

  final Honour honour;
  final double medal;
  final int index;
  final bool showCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const peg = HonourRail._rail / 2;
    final hung = SizedBox(
      width: medal,
      height: peg + HonourRail._cord + medal * (1 + Medallion.ribbonRoom),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CordPainter(top: peg, length: HonourRail._cord + peg, medal: medal),
            ),
          ),
          Positioned(
            left: 0,
            top: peg + HonourRail._cord,
            child: Medallion(honour: honour, size: medal),
          ),
          Positioned(
            left: medal / 2 - 9,
            top: peg - 9,
            width: 18,
            height: 18,
            child: const CustomPaint(painter: _PegPainter()),
          ),
        ],
      ),
    );
    final count = honour.nextGoal == null ? null : '${honour.count.clamp(0, honour.nextGoal!)} / ${honour.nextGoal}';

    return GuildPressable(
      semanticLabel: [honour.name, tierLabel(honour), if (!honour.complete) 'Next: ${honour.task}', ?count].join('. '),
      haptic: true,
      pressedScale: 0.95,
      onTap: onTap,
      child: Column(
        children: [
          _Swing(index: index, child: hung),
          const SizedBox(height: GuildSpace.xs),
          Text(
            honour.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: GuildText.hand(GuildType.md, color: honour.earned ? CabinColors.onWood : CabinColors.onWoodSoft),
          ),
          const SizedBox(height: 2),
          TierStars(honour: honour),
          if (showCount && count != null) ...[
            const SizedBox(height: 2),
            Text(count, style: GuildText.label(GuildType.xs, color: CabinColors.onWoodSoft)),
          ],
        ],
      ),
    );
  }
}

/// Swings a medal about its peg when it is first hung, settling quickly.
class _Swing extends StatelessWidget {
  const _Swing({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = min(index * 0.07, 0.5);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1800),
      child: child,
      builder: (context, t, child) {
        final s = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
        final angle = 0.22 * exp(-4.2 * s) * cos(s * 15) * (index.isEven ? 1 : -1);
        return Transform.rotate(
          angle: angle,
          alignment: const Alignment(0, -1),
          origin: const Offset(0, HonourRail._rail / 2),
          child: child,
        );
      },
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rail = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3));
    canvas.drawRRect(
      rail.shift(const Offset(0, 5)),
      Paint()
        ..color = CabinColors.seam.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(
      rail,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCFA16C), CabinColors.pine, CabinColors.pineDeep],
        ).createShader(Offset.zero & size),
    );
    final grain = Sketch.pen(CabinColors.pineDeep.withValues(alpha: 0.5), 1);
    for (final y in [size.height * 0.35, size.height * 0.68]) {
      final path = Path()..moveTo(6, y);
      for (var x = 6.0; x < size.width - 6; x += 14) {
        path.lineTo(x, y + sin(x / 19) * 1.2);
      }
      canvas.drawPath(path, grain);
    }
    canvas.drawRRect(rail, Sketch.pen(GuildColors.ink, 1.6));
    paintNail(canvas, Offset(10, size.height / 2), radius: 3.5);
    paintNail(canvas, Offset(size.width - 10, size.height / 2), radius: 3.5);
  }

  @override
  bool shouldRepaint(_RailPainter old) => false;
}

class _PegPainter extends CustomPainter {
  const _PegPainter();

  @override
  void paint(Canvas canvas, Size size) => paintPeg(canvas, size.center(Offset.zero), radius: size.width / 2 - 1);

  @override
  bool shouldRepaint(_PegPainter old) => false;
}

/// A cord from the peg, splitting in two to hold the medal by its rim.
class _CordPainter extends CustomPainter {
  const _CordPainter({required this.top, required this.length, required this.medal});

  final double top;
  final double length;
  final double medal;

  @override
  void paint(Canvas canvas, Size size) {
    final peg = Offset(medal / 2, top);
    final cord = Sketch.pen(const Color(0xFFCDB48A), 1.6);
    final shade = Sketch.pen(CabinColors.seam.withValues(alpha: 0.4), 1.6);
    for (final dx in [-medal * 0.26, medal * 0.26]) {
      final end = Offset(medal / 2 + dx, top + length - top + medal * 0.12);
      canvas.drawLine(peg + const Offset(1.5, 2), end + const Offset(1.5, 2), shade);
      canvas.drawLine(peg, end, cord);
    }
  }

  @override
  bool shouldRepaint(_CordPainter old) => old.top != top || old.length != length || old.medal != medal;
}
