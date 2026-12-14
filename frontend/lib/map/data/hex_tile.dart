/// Where a journey stands. The backend sends a plain string; anything we
/// don't know yet becomes [unknown] instead of breaking the map. 
enum JourneyStatus {
  active,
  completed,
  unknown;

  static JourneyStatus parse(String? raw) => switch (raw?.toUpperCase()) {
        'ACTIVE' => active,
        'COMPLETED' || 'FINISHED' || 'DONE' => completed,
        _ => unknown,
      };
}

/// One hexagon on the map: one journey. Mirrors the backend's HexTileDto.
class HexTile {
  const HexTile({
    required this.id,
    required this.title,
    required this.tileType,
    required this.q,
    required this.r,
    required this.status,
    required this.totalQuests,
    required this.completedQuests,
  });

  final int id;
  final String title;

  /// Decides the picture, see tile_art.dart.
  final String tileType;

  /// Axial hex coordinates. May be negative; (0, 0) is not guaranteed to exist.
  final int q;
  final int r;

  final JourneyStatus status;
  final int totalQuests;
  final int completedQuests;

  /// 0..1, or 0 when the journey has no quests yet.
  double get progress => totalQuests == 0 ? 0 : completedQuests / totalQuests;

  /// Throws if a required field is missing or has the wrong type.
  factory HexTile.fromJson(Map<String, dynamic> json) => HexTile(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        tileType: json['tileType'] as String,
        q: (json['q'] as num).toInt(),
        r: (json['r'] as num).toInt(),
        status: JourneyStatus.parse(json['status'] as String?),
        totalQuests: (json['totalQuests'] as num?)?.toInt() ?? 0,
        completedQuests: (json['completedQuests'] as num?)?.toInt() ?? 0,
      );
}