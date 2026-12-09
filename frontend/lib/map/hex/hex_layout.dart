import 'dart:math';
import 'dart:ui';

/// Pointy-top hexagons on an axial (q, r) grid.
///
/// Positions are relative to hex (0, 0). A tile's position always comes from
/// the backend's q and r; the app never decides where a tile goes.
class HexLayout {
  const HexLayout({this.size = 64});

  /// Distance from a hexagon's centre to a corner, in logical pixels.
  final double size;

  /// Pointy-top: the corners are at the top and bottom.
  double get width => sqrt(3) * size;
  double get height => 2 * size;

  /// Centre of hex (q, r).
  Offset center(int q, int r) =>
      Offset(size * sqrt(3) * (q + r / 2), size * 1.5 * r);

  /// The six corners around [center], clockwise, starting at the upper right.
  List<Offset> corners(Offset center) => [
        for (var i = 0; i < 6; i++)
          center +
              Offset.fromDirection((60 * i - 30) * pi / 180, size),
      ];

  Path hexPath(Offset center) {
    final points = corners(center);
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  /// The smallest rectangle that holds hexagons with these centres.
  Rect boundsOf(Iterable<Offset> centers) {
    var left = double.infinity, top = double.infinity;
    var right = double.negativeInfinity, bottom = double.negativeInfinity;
    for (final c in centers) {
      left = min(left, c.dx - width / 2);
      right = max(right, c.dx + width / 2);
      top = min(top, c.dy - height / 2);
      bottom = max(bottom, c.dy + height / 2);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}