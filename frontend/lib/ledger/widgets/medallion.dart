import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/board_header.dart' show toRoman;
import '../../guildhall/widgets/ornaments.dart';
import '../../guildhall/widgets/sketch.dart';
import '../data/honours.dart';
import '../theme/ledger_theme.dart';

/// An honour, struck as a medal: copper, silver or gold by tier, hung on a
/// ribbon once earned. Unearned honours are a dull iron seal with the
/// art pressed in as a shadow, and a lock.
class Medallion extends StatelessWidget {
  const Medallion({super.key, required this.honour, this.size = 64});

  final Honour honour;
  final double size;

  /// The ribbon hangs below the medal; this much room is kept for it.
  static const ribbonRoom = 0.2;

  @override
  Widget build(BuildContext context) {
    final metal = Metal.forTier(honour.tier, honour.tiers);
    final art = size * 0.44;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * (1 + ribbonRoom),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MedalPainter(metal, earned: honour.earned, seed: stableSeed(honour.id)),
              ),
            ),
            Positioned(
              left: (size - art) / 2,
              top: (size - art) / 2,
              child: Image.asset(
                honour.art,
                width: art,
                height: art,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                color: honour.earned ? null : Metal.none.light,
                colorBlendMode: honour.earned ? null : BlendMode.srcIn,
              ),
            ),
            if (!honour.earned)
              Positioned(
                right: -size * 0.04,
                top: size * 0.62,
                child: WaxSeal(size: size * 0.36),
              ),
          ],
        ),
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  _MedalPainter(this.metal, {required this.earned, required this.seed});

  final Metal metal;
  final bool earned;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.width;
    final c = Offset(d / 2, d / 2);
    final r = d / 2 - 2;

    if (earned) _paintRibbon(canvas, c, r);

    // The scalloped rim.
    const bumps = 16;
    final rim = Path();
    for (var i = 0; i <= bumps * 8; i++) {
      final a = i / (bumps * 8) * 2 * pi;
      final rr = r * (0.94 + 0.06 * cos(a * bumps));
      final p = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? rim.moveTo(p.dx, p.dy) : rim.lineTo(p.dx, p.dy);
    }
    rim.close();
    canvas.drawPath(rim.shift(GuildShadow.box), Paint()..color = GuildShadow.color);
    canvas.drawPath(
      rim,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.45),
          radius: 0.9,
          colors: [metal.light, metal.dark],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(rim, Sketch.pen(GuildColors.shadow, 1.5));

    // The face, and the stitched ring around it.
    final face = r * 0.72;
    canvas.drawCircle(c, face, Paint()..color = earned ? GuildColors.vellum : CabinColors.woodDark);
    if (earned) {
      // A highlight, as if the face catches the light.
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: face)));
      canvas.drawCircle(
        c + Offset(-face * 0.35, -face * 0.4),
        face * 0.7,
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
      canvas.restore();
    }
    canvas.drawCircle(c, face, Sketch.pen(GuildColors.shadow, 1.4));
    final ring = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.83));
    drawDashedPath(canvas, ring, Sketch.pen(metal.mark.withValues(alpha: 0.45), 1.2), dash: 3, gap: 3);

    // A few pencil flecks, so no two medals look stamped from one mould.
    final pen = Random(seed);
    final fleck = Sketch.pen(GuildColors.shadow.withValues(alpha: 0.22), 1);
    for (var i = 0; i < 5; i++) {
      final a = pen.nextDouble() * 2 * pi;
      final p = c + Offset(cos(a), sin(a)) * r * (0.86 + pen.nextDouble() * 0.06);
      canvas.drawLine(p, p + Offset(cos(a + 1.4), sin(a + 1.4)) * 2.4, fleck);
    }
  }

  /// Two ribbon tails hanging from behind the medal, notched at the ends.
  void _paintRibbon(Canvas canvas, Offset c, double r) {
    final w = r * 0.42;
    final drop = r * 1.32;
    Path tail(double lean) {
      final top = c + Offset(lean * r * 0.12, r * 0.2);
      final foot = c + Offset(lean * r * 0.62, drop);
      final side = Offset(w / 2, 0);
      return Path()
        ..moveTo(top.dx - side.dx, top.dy)
        ..lineTo(top.dx + side.dx, top.dy)
        ..lineTo(foot.dx + side.dx, foot.dy)
        ..lineTo(foot.dx, foot.dy - w * 0.4)
        ..lineTo(foot.dx - side.dx, foot.dy)
        ..close();
    }

    for (final (lean, color) in [(-1.0, GuildColors.brick), (1.0, GuildColors.indigo)]) {
      final path = tail(lean);
      canvas.drawPath(path.shift(GuildShadow.small), Paint()..color = GuildShadow.color);
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, Sketch.pen(GuildColors.shadow, 1.2));
    }
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.metal != metal || old.earned != earned || old.seed != seed;
}

/// Small stars under a medal: one per tier, lit for each tier earned.
class TierStars extends StatelessWidget {
  const TierStars({super.key, required this.honour, this.size = 13, this.onPaper = false});

  /// Drawn on parchment rather than on the wall: darker, to be seen.
  const TierStars.onPaper({super.key, required this.honour, this.size = 15}) : onPaper = true;

  final Honour honour;
  final double size;
  final bool onPaper;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tierLabel(honour),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < honour.tiers; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: ChalkStar(
                  size: size,
                  seed: i + stableSeed(honour.id),
                  color: i < honour.tier
                      ? (onPaper ? GuildColors.bronze : GuildColors.goldBright)
                      : (onPaper ? GuildColors.tan : GuildColors.chalkLine.withValues(alpha: 0.4)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String tierLabel(Honour honour) {
  if (!honour.earned) return 'Not yet earned';
  return 'Tier ${toRoman(honour.tier)} of ${toRoman(honour.tiers)}';
}
