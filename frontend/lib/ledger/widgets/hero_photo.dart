import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../guildhall/data/models.dart';
import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/board_header.dart' show toRoman;
import '../../guildhall/widgets/pressable.dart';
import '../../guildhall/widgets/sketch.dart';
import '../data/guild_card.dart';
import '../theme/ledger_theme.dart';
import 'cabin.dart';

/// The hero's portrait as an old photograph hung on the cabin wall: their
/// avatar and companion in sepia, their name written along the bottom, and
/// what they wear hung around it. The hat hangs off the top right corner,
/// the cloak from a peg beside it, and a worn frame gilds the print.
class HeroPhoto extends StatelessWidget {
  const HeroPhoto({super.key, required this.card, this.hero, this.onTap, this.maxPaperWidth = 250});

  final GuildCard card;

  /// The hero's standing, for the rank written under their name.
  final HeroProgress? hero;

  /// Opens the portrait for dressing. Without it the photo is only shown.
  final VoidCallback? onTap;

  final double maxPaperWidth;

  /// How far the photo leans on its string.
  static const _lean = -0.035;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final paperWidth = min(width * 0.6, maxPaperWidth);
        final paperSize = Size(paperWidth, paperWidth * 1.26);
        // Centred, with room above for the hat on the corner. The hat and the
        // cloak overhang either side by about the same.
        final top = paperSize.width * 0.34;
        final left = (width - paperSize.width) / 2;
        final photo = Offset(left, top) & paperSize;
        final height = photo.bottom + paperSize.width * 0.08;

        // The photo's corners, once it leans.
        Offset corner(Offset p) {
          final c = photo.center;
          final d = p - c;
          return c + Offset(d.dx * cos(_lean) - d.dy * sin(_lean), d.dx * sin(_lean) + d.dy * cos(_lean));
        }

        final topRight = corner(photo.topRight);
        final hat = paperSize.width * 0.46;
        final cape = paperSize.width * 0.52;
        final peg = Offset(photo.left - cape * 0.36, photo.top + paperSize.height * 0.16);

        final scene = SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HangingPainter(
                    nail: Offset(photo.center.dx, top * 0.3),
                    left: corner(Offset(photo.left + paperSize.width * 0.22, photo.top + 2)),
                    right: corner(Offset(photo.right - paperSize.width * 0.22, photo.top + 2)),
                  ),
                ),
              ),
              if (card.cape != null)
                Positioned(
                  left: peg.dx - cape / 2,
                  top: peg.dy - cape * 0.17,
                  width: cape,
                  height: cape,
                  child: Transform.rotate(
                    angle: -0.09,
                    alignment: const Alignment(0, -0.66),
                    child: _Ware(asset: GuildCard.art(card.cape!)),
                  ),
                ),
              Positioned(
                left: peg.dx - 12,
                top: peg.dy - 12,
                width: 24,
                height: 24,
                child: const CustomPaint(painter: _PegPainter()),
              ),
              Positioned.fromRect(
                rect: photo,
                child: Transform.rotate(
                  angle: _lean,
                  child: OldPhoto(card: card, hero: hero),
                ),
              ),
              if (card.head != null)
                Positioned(
                  left: topRight.dx - hat * 0.62,
                  top: topRight.dy - hat * 0.64,
                  width: hat,
                  height: hat,
                  child: Transform.rotate(
                    angle: 0.36,
                    alignment: const Alignment(0, 0.52),
                    child: _Ware(asset: GuildCard.art(card.head!)),
                  ),
                )
              else
                Positioned(
                  left: topRight.dx + 4,
                  top: topRight.dy - 14,
                  width: 12,
                  height: 12,
                  child: const CustomPaint(painter: _NailPainter()),
                ),
            ],
          ),
        );

        if (onTap == null) return Semantics(image: true, label: card.describe(), excludeSemantics: true, child: scene);
        return GuildPressable(
          semanticLabel: '${card.describe()}. Change your look',
          pressedScale: 0.98,
          haptic: true,
          onTap: onTap!,
          child: ExcludeSemantics(child: scene),
        );
      },
    );
  }
}

class _Ware extends StatelessWidget {
  const _Ware({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return Image.asset(asset, fit: BoxFit.contain, filterQuality: FilterQuality.medium, gaplessPlayback: true);
  }
}

class _HangingPainter extends CustomPainter {
  const _HangingPainter({required this.nail, required this.left, required this.right});

  final Offset nail;
  final Offset left;
  final Offset right;

  @override
  void paint(Canvas canvas, Size size) {
    final cord = Sketch.pen(const Color(0xFFCDB48A), 1.6);
    final shadow = Sketch.pen(CabinColors.seam.withValues(alpha: 0.45), 1.6);
    for (final end in [left, right]) {
      canvas.drawLine(nail + const Offset(2, 3), end + const Offset(2, 3), shadow);
      canvas.drawLine(nail, end, cord);
    }
    paintNail(canvas, nail, radius: 4.5);
  }

  @override
  bool shouldRepaint(_HangingPainter old) => old.nail != nail || old.left != left || old.right != right;
}

class _PegPainter extends CustomPainter {
  const _PegPainter();

  @override
  void paint(Canvas canvas, Size size) => paintPeg(canvas, size.center(Offset.zero), radius: size.width / 2 - 2);

  @override
  bool shouldRepaint(_PegPainter old) => false;
}

class _NailPainter extends CustomPainter {
  const _NailPainter();

  @override
  void paint(Canvas canvas, Size size) => paintNail(canvas, size.center(Offset.zero), radius: size.width / 2 - 1);

  @override
  bool shouldRepaint(_NailPainter old) => false;
}

/// The photograph itself: an aged print with a wide bottom margin for the
/// name. The picture is in sepia, faded, grainy and scratched. A worn frame
/// sets it in beaten gold with four garnets.
class OldPhoto extends StatelessWidget {
  const OldPhoto({super.key, required this.card, this.hero});

  final GuildCard card;
  final HeroProgress? hero;

  /// Most of the way to sepia, so a hint of the hand-tinted color is left,
  /// and faded so the blacks have gone brown.
  static const _sepia = <double>[
    0.40, 0.54, 0.13, 0, 32, //
    0.24, 0.60, 0.12, 0, 28, //
    0.19, 0.37, 0.21, 0, 24, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final frame = card.framed ? size.width * 0.07 : 0.0;
        final paper = (Offset.zero & size).deflate(frame);
        final margin = paper.width * 0.06;
        final caption = paper.height * 0.2;
        final picture = Rect.fromLTRB(
          paper.left + margin,
          paper.top + margin,
          paper.right - margin,
          paper.bottom - caption,
        );
        final rank = hero == null ? null : '${hero!.rankTitle} ${toRoman(hero!.level)}';
        final under = [if (card.titleText != null) '“${card.titleText}”', ?rank].join('  ·  ');

        return CustomPaint(
          painter: _PrintPainter(paper: paper, picture: picture, framed: card.framed),
          foregroundPainter: _AgePainter(paper: paper, picture: picture),
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: picture,
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColorFiltered(
                        colorFilter: const ColorFilter.matrix(_sepia),
                        child: _Sitting(card: card),
                      ),
                      const CustomPaint(painter: _FilmPainter()),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: picture.left,
                right: size.width - picture.right,
                top: picture.bottom + caption * 0.08,
                height: caption * 0.84,
                // Written on the print: it shrinks to fit rather than spill off it.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        card.name,
                        maxLines: 1,
                        style: GuildText.title(paper.width * 0.095, color: CabinColors.inkBrown),
                      ),
                      if (under.isNotEmpty)
                        Text(
                          under,
                          maxLines: 1,
                          style: GuildText.hand(
                            paper.width * 0.066,
                            color: CabinColors.inkBrown.withValues(alpha: 0.85),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Who sat for the photograph: the hero's avatar, and their companion at
/// their feet, in front of a painted studio backdrop.
class _Sitting extends StatelessWidget {
  const _Sitting({required this.card});

  final GuildCard card;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final companion = card.companion;
        final portrait = card.portrait;
        final heroSize = h * 0.94;
        final heroX = companion == null ? 0.5 : 0.4;
        final pet = h * 0.44;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _StudioPainter(heroX: heroX, companion: companion != null),
              ),
            ),
            Positioned(
              left: w * heroX - heroSize / 2,
              top: h * 0.99 - heroSize,
              width: heroSize,
              height: heroSize,
              child: portrait == null
                  ? const CustomPaint(painter: _SilhouettePainter())
                  : Image.asset(GuildCard.art(portrait), fit: BoxFit.contain, filterQuality: FilterQuality.medium),
            ),
            if (companion != null)
              Positioned(
                left: w * 0.8 - pet / 2,
                top: h * 0.97 - pet,
                width: pet,
                height: pet,
                child: Image.asset(GuildCard.art(companion), fit: BoxFit.contain, filterQuality: FilterQuality.medium),
              ),
          ],
        );
      },
    );
  }
}

class _StudioPainter extends CustomPainter {
  const _StudioPainter({required this.heroX, required this.companion});

  final double heroX;
  final bool companion;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.35),
          radius: 0.9,
          colors: [Color(0xFFD8CBB4), Color(0xFF8C7A64)],
        ).createShader(all),
    );
    // A painted drape, hanging in soft folds behind the sitter.
    final folds = Paint()
      ..color = const Color(0x22000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.05;
    for (var i = 0; i < 4; i++) {
      final x = size.width * (0.08 + i * 0.29);
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..quadraticBezierTo(x + size.width * 0.06, size.height * 0.4, x - size.width * 0.02, size.height * 0.78),
        folds,
      );
    }
    final floor = Rect.fromLTRB(0, size.height * 0.8, size.width, size.height);
    canvas.drawRect(floor, Paint()..color = const Color(0xFF7A6852));
    canvas.drawLine(
      floor.topLeft,
      floor.topRight,
      Paint()
        ..color = const Color(0x55000000)
        ..strokeWidth = 1.5,
    );
    final shade = Paint()..color = const Color(0x40000000);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * heroX, size.height * 0.95),
        width: size.width * 0.5,
        height: size.height * 0.06,
      ),
      shade,
    );
    if (companion) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.8, size.height * 0.95),
          width: size.width * 0.26,
          height: size.height * 0.05,
        ),
        shade,
      );
    }
  }

  @override
  bool shouldRepaint(_StudioPainter old) => old.heroX != heroX || old.companion != companion;
}

/// Before the hero has an avatar: a figure in shadow, as on a plate that was
/// never quite exposed.
class _SilhouettePainter extends CustomPainter {
  const _SilhouettePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()..color = const Color(0xC0352A20);
    canvas.drawCircle(Offset(w * 0.5, h * 0.4), w * 0.13, fill);
    final body = Path()
      ..moveTo(w * 0.26, h * 0.98)
      ..quadraticBezierTo(w * 0.27, h * 0.58, w * 0.5, h * 0.56)
      ..quadraticBezierTo(w * 0.73, h * 0.58, w * 0.74, h * 0.98)
      ..close();
    canvas.drawPath(body, fill);
  }

  @override
  bool shouldRepaint(_SilhouettePainter old) => false;
}

/// What years do to a print: dark corners, grain, dust and a few scratches.
class _FilmPainter extends CustomPainter {
  const _FilmPainter();

  static final _cache = <Size, (Path, Path, Path)>{};

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          radius: 0.78,
          colors: [CabinColors.sepiaDeep.withValues(alpha: 0), CabinColors.sepiaDeep.withValues(alpha: 0.62)],
          stops: const [0.55, 1],
        ).createShader(all),
    );
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.center,
          colors: [const Color(0xFFFFF3D6).withValues(alpha: 0.28), const Color(0xFFFFF3D6).withValues(alpha: 0)],
        ).createShader(all),
    );

    if (_cache.length > 8) _cache.clear();
    final (dark, light, scratches) = _cache.putIfAbsent(size, () => _wear(size));
    canvas.drawPath(dark, Paint()..color = CabinColors.sepiaDeep.withValues(alpha: 0.22));
    canvas.drawPath(light, Paint()..color = const Color(0xFFFFF6E0).withValues(alpha: 0.32));
    canvas.drawPath(scratches, Sketch.pen(const Color(0xFFFFF6E0).withValues(alpha: 0.4), 0.8));
  }

  static (Path, Path, Path) _wear(Size size) {
    final pen = Random(1887);
    final dark = Path();
    final light = Path();
    final grains = (size.width * size.height / 60).round();
    for (var i = 0; i < grains; i++) {
      final p = Offset(pen.nextDouble() * size.width, pen.nextDouble() * size.height);
      (i.isEven ? dark : light).addOval(Rect.fromCircle(center: p, radius: 0.35 + pen.nextDouble() * 0.5));
    }
    for (var i = 0; i < 9; i++) {
      final p = Offset(pen.nextDouble() * size.width, pen.nextDouble() * size.height);
      light.addOval(Rect.fromCircle(center: p, radius: 0.8 + pen.nextDouble() * 1.2));
    }
    final scratches = Path();
    for (var i = 0; i < 3; i++) {
      final x = size.width * (0.15 + pen.nextDouble() * 0.7);
      final y = pen.nextDouble() * size.height * 0.5;
      final length = size.height * (0.2 + pen.nextDouble() * 0.4);
      scratches
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 6 - pen.nextDouble() * 12, y + length / 2, x + 4 - pen.nextDouble() * 8, y + length);
    }
    return (dark, light, scratches);
  }

  @override
  bool shouldRepaint(_FilmPainter old) => false;
}

/// The print's paper, or the gilt frame it is set in, and its shadow on the wall.
class _PrintPainter extends CustomPainter {
  const _PrintPainter({required this.paper, required this.picture, required this.framed});

  final Rect paper;
  final Rect picture;
  final bool framed;

  static Path _paperShape(Rect r) {
    // A corner folded over at the bottom right.
    final fold = r.width * 0.09;
    return Path()
      ..moveTo(r.left, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, r.bottom - fold)
      ..lineTo(r.right - fold, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all.shift(const Offset(4, 7)),
      Paint()
        ..color = CabinColors.seam.withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    if (framed) _paintFrame(canvas, all);

    final shape = framed ? (Path()..addRect(paper)) : _paperShape(paper);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.95,
          colors: [CabinColors.photoPaper, CabinColors.photoPaperDark],
          stops: [0.55, 1],
        ).createShader(paper),
    );
    // Foxing: the brown spots old paper takes on.
    final spots = Paint()..color = CabinColors.sepia.withValues(alpha: 0.16);
    canvas.drawCircle(
      Offset(paper.left + paper.width * 0.82, paper.bottom - paper.height * 0.08),
      paper.width * 0.05,
      spots,
    );
    canvas.drawCircle(
      Offset(paper.left + paper.width * 0.12, paper.top + paper.height * 0.03),
      paper.width * 0.025,
      spots,
    );
    canvas.drawRect(picture.inflate(1), Paint()..color = CabinColors.sepiaDeep.withValues(alpha: 0.5));

    if (!framed) {
      canvas.drawPath(shape, Sketch.pen(CabinColors.sepia, 1.2));
      final fold = paper.width * 0.09;
      final flap = Path()
        ..moveTo(paper.right, paper.bottom - fold)
        ..lineTo(paper.right - fold, paper.bottom - fold)
        ..lineTo(paper.right - fold, paper.bottom)
        ..close();
      canvas.drawPath(flap, Paint()..color = CabinColors.photoPaperDark);
      canvas.drawPath(flap, Sketch.pen(CabinColors.sepia, 1.1));
    }
  }

  /// Beaten gold with an inner line, and a garnet at the middle of each side,
  /// as the Starlit Frame is drawn.
  void _paintFrame(Canvas canvas, Rect all) {
    final band = paper.left - all.left;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GuildColors.goldBright, GuildColors.gold, CabinColors.brassDeep],
        ).createShader(all),
    );
    canvas.drawRect(all.deflate(band * 0.45), Sketch.pen(GuildColors.ink, 1.4));
    canvas.drawRect(all.deflate(1), Sketch.pen(GuildColors.ink, 2));
    canvas.drawRect(paper, Sketch.pen(GuildColors.ink, 1.6));
    final c = all.center;
    for (final p in [
      Offset(c.dx, all.top + band / 2),
      Offset(c.dx, all.bottom - band / 2),
      Offset(all.left + band / 2, c.dy),
      Offset(all.right - band / 2, c.dy),
    ]) {
      canvas.drawCircle(p, band * 0.42, Paint()..color = GuildColors.brick);
      canvas.drawCircle(p - Offset(band * 0.12, band * 0.12), band * 0.12, Paint()..color = const Color(0x66FFFFFF));
      canvas.drawCircle(p, band * 0.42, Sketch.pen(GuildColors.ink, 1.4));
    }
  }

  @override
  bool shouldRepaint(_PrintPainter old) => old.paper != paper || old.picture != picture || old.framed != framed;
}

/// A crease across the print, laid over everything.
class _AgePainter extends CustomPainter {
  const _AgePainter({required this.paper, required this.picture});

  final Rect paper;
  final Rect picture;

  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(paper.left, paper.top + paper.height * 0.62);
    final b = Offset(paper.left + paper.width * 0.38, paper.bottom);
    canvas.drawLine(a, b, Sketch.pen(const Color(0xFFFFF6E0).withValues(alpha: 0.35), 1));
    canvas.drawLine(
      a + const Offset(1, 1),
      b + const Offset(1, 1),
      Sketch.pen(CabinColors.sepiaDeep.withValues(alpha: 0.18), 1),
    );
  }

  @override
  bool shouldRepaint(_AgePainter old) => old.paper != paper || old.picture != picture;
}

/// The hero's rank on a small brass plate screwed to the wall under the
/// photograph, with how far they are into their level.
class RankPlaque extends StatelessWidget {
  const RankPlaque({super.key, required this.hero, this.width = 250});

  final HeroProgress hero;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Level ${hero.level}. ${hero.xp} of ${hero.xpToNext} XP to level ${hero.level + 1}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: CustomPaint(
          painter: const _PlaquePainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 10, 26, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Engraved to fit the plate: the words shrink rather than run off it.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Level ${hero.level}',
                          style: GuildText.title(GuildTitle.lg, color: CabinColors.inkBrown),
                        ),
                      ),
                    ),
                    const SizedBox(width: GuildSpace.md),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${hero.xp} / ${hero.xpToNext} XP',
                          style: GuildText.label(GuildType.sm, color: CabinColors.inkBrown),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _Groove(value: hero.progress),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaquePainter extends CustomPainter {
  const _PlaquePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8));
    canvas.drawRRect(r.shift(const Offset(2, 4)), Paint()..color = CabinColors.seam.withValues(alpha: 0.6));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CabinColors.brassLight, CabinColors.brass, Color(0xFFB48D45)],
          stops: [0, 0.5, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(r.deflate(4), Sketch.pen(CabinColors.brassDeep.withValues(alpha: 0.7), 1));
    canvas.drawRRect(r, Sketch.pen(GuildColors.ink, 1.8));
    for (final x in [12.0, size.width - 12]) {
      final c = Offset(x, size.height / 2);
      canvas.drawCircle(c, 4, Paint()..color = CabinColors.brassDeep);
      canvas.drawLine(c - const Offset(2.5, 2.5), c + const Offset(2.5, 2.5), Sketch.pen(GuildColors.ink, 1.1));
      canvas.drawCircle(c, 4, Sketch.pen(GuildColors.ink, 1.1));
    }
  }

  @override
  bool shouldRepaint(_PlaquePainter old) => false;
}

/// An engraved groove, filled with dark enamel as far as the hero has come.
class _Groove extends StatelessWidget {
  const _Groove({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 700),
      curve: GuildMotion.easeOut,
      builder: (context, v, _) => SizedBox(
        height: 10,
        width: double.infinity,
        child: CustomPaint(painter: _GroovePainter(v)),
      ),
    );
  }
}

class _GroovePainter extends CustomPainter {
  const _GroovePainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    canvas.drawRRect(track, Paint()..color = CabinColors.brassDeep.withValues(alpha: 0.55));
    if (value > 0) {
      final fill = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, max(size.height, size.width * value), size.height),
        Radius.circular(size.height / 2),
      );
      canvas.drawRRect(fill, Paint()..color = GuildColors.brickDeep);
      canvas.drawLine(
        Offset(size.height / 2, 3),
        Offset(fill.right - size.height / 2, 3),
        Sketch.pen(const Color(0x55FFFFFF), 1.4),
      );
    }
    canvas.drawRRect(track, Sketch.pen(GuildColors.ink, 1.3));
  }

  @override
  bool shouldRepaint(_GroovePainter old) => old.value != value;
}
