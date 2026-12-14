import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/hex/hex_layout.dart';
import 'package:lifebuddy/map/hex/tile_art.dart';
import 'package:lifebuddy/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// A single hexagon. Must be given exactly the hexagon's bounding box
/// ([HexLayout.width] by [HexLayout.height]).
///
/// Taps only count inside the hexagon: the clip also clips hit-testing, so
/// the empty corners of the box belong to the neighbouring tiles.
class HexTileWidget extends StatefulWidget {
  const HexTileWidget({
    super.key,
    required this.tile,
    required this.layout,
    required this.onTap,
  });

  final HexTile tile;
  final HexLayout layout;
  final VoidCallback onTap;

  @override
  State<HexTileWidget> createState() => _HexTileWidgetState();
}

class _HexTileWidgetState extends State<HexTileWidget> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final layout = widget.layout;
    final completed = tile.status == JourneyStatus.completed;
    final art = tileArtFor(tile.tileType);
    const fallback = ColoredBox(color: AppColors.parchmentSage);
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.parchmentLight,
          height: 1.15,
        );

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: widget.onTap,
      label: '${tile.title}, ${tile.completedQuests} of ${tile.totalQuests} '
          'quests done${completed ? ', completed' : ''}',
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: ClipPath(
          clipper: _HexClipper(layout),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            onTap: widget.onTap,
            child: SizedBox(
              width: layout.width,
              height: layout.height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (art == null)
                    fallback
                  else
                    Image.asset(
                      art,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => fallback,
                    ),
                  CustomPaint(
                    painter: _HexBorderPainter(
                      layout: layout,
                      color: completed ? AppColors.gold : AppColors.woodDark,
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, -0.5),
                    child: completed
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold,
                            size: 24,
                          )
                        : _Pill(
                            child: Text(
                              '${tile.completedQuests}/${tile.totalQuests}',
                              style: labelStyle,
                            ),
                          ),
                  ),
                  Align(
                    alignment: const Alignment(0, 0.6),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: layout.width * 0.12,
                      ),
                      child: _Pill(
                        child: Text(
                          tile.title,
                          style: labelStyle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.night.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: child,
      ),
    );
  }
}

class _HexClipper extends CustomClipper<Path> {
  const _HexClipper(this.layout);

  final HexLayout layout;

  @override
  Path getClip(Size size) =>
      layout.hexPath(Offset(size.width / 2, size.height / 2));

  @override
  bool shouldReclip(_HexClipper oldClipper) =>
      oldClipper.layout.size != layout.size;
}

class _HexBorderPainter extends CustomPainter {
  const _HexBorderPainter({required this.layout, required this.color});

  final HexLayout layout;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      layout.hexPath(size.center(Offset.zero)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 // half of it falls outside the clip
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_HexBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.layout.size != layout.size;
}