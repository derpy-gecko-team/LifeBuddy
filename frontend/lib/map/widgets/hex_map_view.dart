import 'dart:math';

import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/hex/hex_layout.dart';
import 'package:lifebuddy/map/widgets/hex_tile_widget.dart';
import 'package:material_ui/material_ui.dart';

/// The map: every tile where the backend put it, on a canvas that can be
/// panned and pinch-zoomed. The first time it is shown it is centred and
/// zoomed out to fit. After that the camera is left alone, so a refresh never
/// yanks the view away from where the user was looking.
class HexMapView extends StatefulWidget {
  const HexMapView({
    super.key,
    required this.tiles,
    required this.onTileTap,
    this.layout = const HexLayout(),
  });

  final List<HexTile> tiles;
  final ValueChanged<HexTile> onTileTap;
  final HexLayout layout;

  @override
  State<HexMapView> createState() => _HexMapViewState();
}

class _HexMapViewState extends State<HexMapView> {
  static const _margin = 56.0; // empty space around the outermost tiles
  static const _fitMinScale = 0.3;
  static const _minScale = 0.2;
  static const _maxScale = 2.5;

  TransformationController? _transform;

  @override
  void dispose() {
    _transform?.dispose();
    super.dispose();
  }

  /// Scale so everything fits (never enlarged past 1), content centred.
  Matrix4 _initialMatrix(Size viewport, Size content) {
    final fit = min(
      viewport.width / content.width,
      viewport.height / content.height,
    );
    final scale = fit.clamp(_fitMinScale, 1.0).toDouble();
    final dx = (viewport.width - content.width * scale) / 2;
    final dy = (viewport.height - content.height * scale) / 2;
    return Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(dx, dy, 0);
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final tiles = [...widget.tiles]..sort((a, b) {
        final byRow = a.r.compareTo(b.r);
        return byRow != 0 ? byRow : a.q.compareTo(b.q);
      });

    final bounds = layout
        .boundsOf(tiles.map((t) => layout.center(t.q, t.r)))
        .inflate(_margin);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        // Created once, with the right position from the very first frame.
        final transform = _transform ??= TransformationController(
          _initialMatrix(viewport, bounds.size),
        );

        return InteractiveViewer(
          transformationController: transform,
          constrained: false,
          minScale: _minScale,
          maxScale: _maxScale,
          boundaryMargin: EdgeInsets.all(max(viewport.width, viewport.height)),
          child: SizedBox(
            width: bounds.width,
            height: bounds.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final tile in tiles)
                  Positioned.fromRect(
                    key: ValueKey(tile.id),
                    rect: Rect.fromCenter(
                      center: layout.center(tile.q, tile.r) - bounds.topLeft,
                      width: layout.width,
                      height: layout.height,
                    ),
                    child: HexTileWidget(
                      tile: tile,
                      layout: layout,
                      onTap: () => widget.onTileTap(tile),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}