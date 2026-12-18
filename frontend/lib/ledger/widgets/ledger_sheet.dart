import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/sketch.dart';
import '../theme/ledger_theme.dart';

/// A page of the hero's ledger: parchment ruled in blue, with a red margin,
/// bound in leather down the left edge, and an optional ribbon bookmark.
class LedgerSheet extends StatelessWidget {
  const LedgerSheet({
    super.key,
    required this.child,
    this.seed = 1,
    this.ribbon = false,
    this.ruled = true,
    this.color = GuildColors.vellum,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 18),
  });

  final Widget child;
  final int seed;
  final bool ribbon;
  final bool ruled;
  final Color color;

  /// Space inside the page, not counting the spine and the margin.
  final EdgeInsets padding;

  static const spine = 14.0;
  static const _margin = 22.0;

  /// Where the writing starts: past the spine and the red margin.
  static const inset = spine + _margin + 6;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SheetPainter(seed: seed, ribbon: ribbon, ruled: ruled, color: color),
      child: Padding(
        padding: padding.copyWith(left: padding.left + inset - 10),
        child: child,
      ),
    );
  }
}

class _SheetPainter extends CustomPainter {
  _SheetPainter({required this.seed, required this.ribbon, required this.ruled, required this.color});

  final int seed;
  final bool ribbon;
  final bool ruled;
  final Color color;

  static const _rowHeight = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    final sketch = Sketch.of(Sketch.box(size, inset: 1), seed);
    sketch.paintFill(canvas, color, shadow: GuildShadow.paper);

    canvas.save();
    canvas.clipPath(sketch.shape);

    const spine = LedgerSheet.spine;
    if (ruled) {
      final rule = Sketch.pen(LedgerColors.rule, 1);
      for (var y = 30.0; y < size.height - 6; y += _rowHeight) {
        canvas.drawLine(Offset(spine + 4, y), Offset(size.width - 4, y), rule);
      }
    }
    final margin = Sketch.pen(LedgerColors.margin, 1.1);
    const x = spine + LedgerSheet._margin;
    canvas.drawLine(const Offset(x, 0), Offset(x, size.height), margin);
    canvas.drawLine(const Offset(x + 3, 0), Offset(x + 3, size.height), margin);

    sketch.paintShading(canvas, strength: 0.55);

    // The leather spine, with its stitching and the shadow it casts.
    canvas.drawRect(Rect.fromLTWH(0, 0, spine, size.height), Paint()..color = LedgerColors.leather);
    canvas.drawRect(
      Rect.fromLTWH(spine, 0, 5, size.height),
      Paint()
        ..shader = LinearGradient(
          colors: [GuildColors.shadow.withValues(alpha: 0.28), GuildColors.shadow.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(spine, 0, 5, size.height)),
    );
    final stitch = Sketch.pen(LedgerColors.stitch, 1.4);
    for (var y = 8.0; y < size.height - 8; y += 11) {
      canvas.drawLine(Offset(spine - 5, y), Offset(spine - 5, y + 5), stitch);
    }
    canvas.restore();

    sketch.paintBorder(canvas);
    canvas.drawLine(
      const Offset(spine, 2),
      Offset(spine, size.height - 2),
      Sketch.pen(GuildColors.shadow.withValues(alpha: 0.6), 1.3),
    );

    if (ribbon) _paintRibbon(canvas, size);
  }

  /// A red silk bookmark hanging over the top edge, near the right.
  void _paintRibbon(Canvas canvas, Size size) {
    const width = 16.0;
    const hang = 46.0;
    final left = size.width - 54;
    final path = Path()
      ..moveTo(left, -7)
      ..lineTo(left + width, -7)
      ..lineTo(left + width, hang)
      ..lineTo(left + width / 2, hang - 7)
      ..lineTo(left, hang)
      ..close();
    canvas.drawPath(path.shift(GuildShadow.small), Paint()..color = GuildShadow.color);
    canvas.drawPath(path, Paint()..color = GuildColors.brick);
    canvas.drawLine(
      Offset(left + width * 0.32, -6),
      Offset(left + width * 0.32, hang - 6),
      Sketch.pen(GuildColors.brickShade.withValues(alpha: 0.35), 1.2),
    );
    canvas.drawPath(path, Sketch.pen(GuildColors.brickShade, 1.4));
  }

  @override
  bool shouldRepaint(_SheetPainter old) =>
      old.seed != seed || old.ribbon != ribbon || old.ruled != ruled || old.color != color;
}
