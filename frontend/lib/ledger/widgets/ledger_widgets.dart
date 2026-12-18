import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/guild_icons.dart';
import '../../guildhall/widgets/ornaments.dart';
import '../../guildhall/widgets/pressable.dart';
import '../../guildhall/widgets/sketch.dart';
import '../theme/ledger_theme.dart';
import 'cabin.dart';

/// A heading painted on the cabin wall above a part of the Ledger.
class LedgerHeading extends StatelessWidget {
  const LedgerHeading(this.title, {super.key, this.art, this.trailing});

  final String title;
  final String? art;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (art != null) ...[GuildArt(art!, height: 30), const SizedBox(width: GuildSpace.sm)],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: GuildText.title(GuildTitle.xl, color: CabinColors.onWood)),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// One line of the hero's accounts: what was done, a run of dots, and how
/// many times.
class DeedLine extends StatelessWidget {
  const DeedLine({super.key, required this.art, required this.label, required this.value});

  final String art;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Image.asset(art, width: 28, height: 28, fit: BoxFit.contain),
              const SizedBox(width: GuildSpace.sm),
              // As wide as the words need, leaving the dots at least a little room.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.54),
                child: Text(label, style: GuildText.hand(GuildType.md)),
              ),
              const Expanded(
                child: Padding(padding: EdgeInsets.fromLTRB(6, 0, 6, 6), child: _Leader()),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.26),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: GuildText.title(GuildTitle.lg, color: GuildColors.ink)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dots that lead the eye from a line's words to its number.
class _Leader extends StatelessWidget {
  const _Leader();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 3,
    child: CustomPaint(painter: _LeaderPainter(), size: Size.infinite),
  );
}

class _LeaderPainter extends CustomPainter {
  const _LeaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = GuildColors.pencil;
    for (var x = 2.0; x < size.width - 1; x += 7) {
      canvas.drawCircle(Offset(x, size.height / 2), 1.1, dot);
    }
  }

  @override
  bool shouldRepaint(_LeaderPainter old) => false;
}

/// A group of preferences on a card tacked to the cabin wall, under a small
/// caption.
class PreferenceGroup extends StatelessWidget {
  const PreferenceGroup({super.key, required this.caption, required this.children, this.seed = 1, this.note});

  final String caption;
  final List<Widget> children;
  final int seed;

  /// A line under the card.
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: GuildSpace.xs, bottom: GuildSpace.sm),
          child: Semantics(
            header: true,
            child: Text(
              caption.toUpperCase(),
              style: GuildText.label(GuildType.xs, color: CabinColors.onWoodSoft, spacing: 2),
            ),
          ),
        ),
        PinnedCard(
          seed: seed,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: GuildSpace.md),
                    child: DashedLine(color: GuildColors.tan, height: 1.2),
                  ),
                children[i],
              ],
            ],
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(GuildSpace.xs, GuildSpace.sm, GuildSpace.xs, 0),
            child: Text(note!, style: GuildText.aside(GuildType.xs, color: CabinColors.onWoodSoft)),
          ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({required this.title, this.subtitle, this.trailing, this.titleColor = GuildColors.ink});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: GuildSpace.lg, vertical: GuildSpace.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: GuildText.hand(GuildType.md, color: titleColor)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: GuildText.body(GuildType.xs)),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: GuildSpace.md), trailing!],
          ],
        ),
      ),
    );
  }
}

/// A preference that is on or off. The whole row flips it.
class PreferenceSwitch extends StatelessWidget {
  const PreferenceSwitch({super.key, required this.title, required this.value, required this.onChanged, this.subtitle});

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return GuildPressable(
      semanticLabel: subtitle == null ? title : '$title. $subtitle',
      toggled: value,
      haptic: true,
      pressedScale: 0.985,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: _PreferenceRow(
        title: title,
        subtitle: subtitle,
        trailing: WaxToggle(on: value),
      ),
    );
  }
}

/// A row that opens something: another page, a picker, a question.
class PreferenceLink extends StatelessWidget {
  const PreferenceLink({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.value,
    this.danger = false,
  });

  final String title;
  final String? subtitle;

  /// The current choice, shown before the chevron.
  final String? value;
  final VoidCallback onTap;

  /// Written in red, for leaving or losing something.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? GuildColors.brickDeep : GuildColors.ink;
    return GuildPressable(
      semanticLabel: [title, ?value, ?subtitle].join('. '),
      haptic: true,
      pressedScale: 0.985,
      onTap: onTap,
      child: _PreferenceRow(
        title: title,
        subtitle: subtitle,
        titleColor: color,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (value != null) Text(value!, style: GuildText.hand(GuildType.md, color: GuildColors.inkSoft)),
            if (!danger) ...[
              const SizedBox(width: GuildSpace.xs),
              const GuildIcon(GuildGlyph.chevronRight, size: 20, color: GuildColors.inkSoft),
            ],
          ],
        ),
      ),
    );
  }
}

/// A preference that is only shown, not changed here.
class PreferenceInfo extends StatelessWidget {
  const PreferenceInfo({super.key, required this.title, required this.value, this.subtitle});

  final String title;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title: $value',
      excludeSemantics: true,
      child: _PreferenceRow(
        title: title,
        subtitle: subtitle,
        trailing: Flexible(
          fit: FlexFit.tight,
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: GuildText.hand(GuildType.md, color: GuildColors.inkSoft),
          ),
        ),
      ),
    );
  }
}

/// An on/off switch: a groove in the parchment with a wax seal that slides
/// along it, gold and checked when on.
class WaxToggle extends StatelessWidget {
  const WaxToggle({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: on ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : GuildMotion.quick,
        curve: GuildMotion.easeOut,
        builder: (context, t, _) => SizedBox(width: 56, height: 32, child: CustomPaint(painter: _TogglePainter(t))),
      ),
    );
  }
}

class _TogglePainter extends CustomPainter {
  _TogglePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Rect.fromLTWH(1.5, 4, size.width - 3, size.height - 8),
      Radius.circular(size.height / 2),
    );
    canvas.drawRRect(track, Paint()..color = Color.lerp(GuildColors.parchmentDark, GuildColors.brickDeep, t)!);
    // The groove's inner shadow, along the top.
    canvas.save();
    canvas.clipRRect(track);
    canvas.drawRRect(track.shift(const Offset(0, 2.5)), Sketch.pen(GuildColors.shadow.withValues(alpha: 0.22), 3));
    canvas.restore();
    canvas.drawRRect(track, Sketch.pen(GuildColors.shadow, 1.5));

    final r = size.height / 2 - 1;
    final c = Offset(lerpDouble(r + 1, size.width - r - 1, t), size.height / 2);
    const bumps = 9;
    final seal = Path();
    for (var i = 0; i <= bumps * 6; i++) {
      final a = i / (bumps * 6) * 2 * pi;
      final rr = r * (0.93 + 0.07 * sin(a * bumps));
      final p = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? seal.moveTo(p.dx, p.dy) : seal.lineTo(p.dx, p.dy);
    }
    seal.close();
    canvas.drawPath(seal.shift(const Offset(1.5, 2)), Paint()..color = GuildShadow.color);
    canvas.drawPath(
      seal,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: [
            Color.lerp(GuildColors.cream, GuildColors.goldBright, t)!,
            Color.lerp(GuildColors.tan, GuildColors.gold, t)!,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(seal, Sketch.pen(GuildColors.shadow, 1.4));

    if (t > 0.05) {
      canvas.save();
      final mark = Size.square(r * 1.1);
      canvas.translate(c.dx - mark.width / 2, c.dy - mark.height / 2);
      final check = checkPath(mark);
      final metric = check.computeMetrics().first;
      canvas.drawPath(metric.extractPath(0, metric.length * t), Sketch.pen(GuildColors.ink, 2.2));
      canvas.restore();
    }
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(_TogglePainter old) => old.t != t;
}

/// A cog drawn in chalk, for the button that opens the preferences.
class CogGlyph extends StatelessWidget {
  const CogGlyph({super.key, this.size = 26, this.color = GuildColors.cream});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _CogPainter(color)),
  );
}

class _CogPainter extends CustomPainter {
  _CogPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.width / 2 - 1;
    final inner = outer * 0.74;
    const teeth = 8;
    final path = Path();
    for (var i = 0; i < teeth; i++) {
      final a = i / teeth * 2 * pi;
      const half = pi / teeth;
      final points = [
        (a - half * 0.95, inner),
        (a - half * 0.42, outer),
        (a + half * 0.42, outer),
        (a + half * 0.95, inner),
      ];
      for (final (angle, radius) in points) {
        final p = c + Offset(cos(angle), sin(angle)) * radius;
        i == 0 && angle == points.first.$1 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    final pen = Sketch.pen(color, 2);
    canvas.drawPath(path, pen);
    canvas.drawCircle(c, outer * 0.3, pen);
  }

  @override
  bool shouldRepaint(_CogPainter old) => old.color != color;
}

/// One of several choices; the chosen one is ticked in ink.
class PreferenceChoice extends StatelessWidget {
  const PreferenceChoice({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return GuildPressable(
      semanticLabel: subtitle == null ? title : '$title. $subtitle',
      checked: selected,
      haptic: true,
      pressedScale: 0.985,
      onTap: onTap,
      child: Row(
        children: [
          if (leading != null)
            Padding(
              padding: const EdgeInsets.only(left: GuildSpace.lg),
              child: leading,
            ),
          Expanded(
            child: _PreferenceRow(
              title: title,
              subtitle: subtitle,
              trailing: InkCheckbox(checked: selected, size: 26),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card of thick paper tacked to the wall with two brass tacks, a little
/// warmer at the bottom where the candlelight falls.
class PinnedCard extends StatelessWidget {
  const PinnedCard({super.key, required this.child, this.seed = 1, this.padding = EdgeInsets.zero});

  final Widget child;
  final int seed;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PinnedCardPainter(seed),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _PinnedCardPainter extends CustomPainter {
  const _PinnedCardPainter(this.seed);

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final card = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4));
    canvas.drawRRect(
      card.shift(const Offset(3, 6)),
      Paint()
        ..color = CabinColors.seam.withValues(alpha: 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRRect(
      card,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [GuildColors.vellum, Color(0xFFEBD7B4)],
        ).createShader(Offset.zero & size),
    );
    final sketch = Sketch.of(Sketch.box(size, inset: 1), seed);
    canvas.save();
    canvas.clipRRect(card);
    canvas.drawPath(sketch.flecks, Sketch.pen(GuildColors.pencil.withValues(alpha: 0.25), 1.1));
    canvas.restore();
    canvas.drawRRect(card, Sketch.pen(GuildColors.pencil, 1.3));
    paintNail(canvas, const Offset(16, 4), radius: 4.5);
    paintNail(canvas, Offset(size.width - 16, 4), radius: 4.5);
  }

  @override
  bool shouldRepaint(_PinnedCardPainter old) => old.seed != seed;
}
