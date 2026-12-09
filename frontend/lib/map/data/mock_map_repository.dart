import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/data/map_repository.dart';

/// Sample map for developing the UI without the backend:
///
///     flutter run --dart-define=MOCK_MAP=true
class MockMapRepository implements MapRepository {
  MockMapRepository({this.latency = const Duration(milliseconds: 400)});

  final Duration latency;

  @override
  Future<List<HexTile>> fetchMap() async {
    await Future<void>.delayed(latency);
    return _tiles;
  }

  // A flower of seven hexes plus two on the outskirts, like a Catan board.
  static const _tiles = <HexTile>[
    HexTile(
      id: 1,
      title: 'Get fit',
      tileType: 'GENERAL',
      q: 0,
      r: 0,
      status: JourneyStatus.active,
      totalQuests: 5,
      completedQuests: 2,
    ),
    HexTile(
      id: 2,
      title: 'Read more books',
      tileType: 'GENERAL',
      q: 1,
      r: 0,
      status: JourneyStatus.active,
      totalQuests: 4,
      completedQuests: 1,
    ),
    HexTile(
      id: 3,
      title: 'Learn Flutter',
      tileType: 'GENERAL',
      q: 1,
      r: -1,
      status: JourneyStatus.completed,
      totalQuests: 6,
      completedQuests: 6,
    ),
    HexTile(
      id: 4,
      title: 'Sleep better',
      tileType: 'GENERAL',
      q: 0,
      r: 1,
      status: JourneyStatus.active,
      totalQuests: 3,
      completedQuests: 0,
    ),
    HexTile(
      id: 5,
      title: 'Cook at home',
      tileType: 'GENERAL',
      q: -1,
      r: 1,
      status: JourneyStatus.active,
      totalQuests: 4,
      completedQuests: 3,
    ),
    HexTile(
      id: 6,
      title: 'Call family weekly',
      tileType: 'GENERAL',
      q: -1,
      r: 0,
      status: JourneyStatus.completed,
      totalQuests: 4,
      completedQuests: 4,
    ),
    HexTile(
      id: 7,
      title: 'Declutter the flat',
      tileType: 'GENERAL',
      q: 0,
      r: -1,
      status: JourneyStatus.active,
      totalQuests: 6,
      completedQuests: 1,
    ),
    HexTile(
      id: 8,
      title: 'Save money',
      tileType: 'GENERAL',
      q: 2,
      r: -1,
      status: JourneyStatus.active,
      totalQuests: 5,
      completedQuests: 0,
    ),
    HexTile(
      id: 9,
      title: 'Morning routine',
      tileType: 'GENERAL',
      q: -2,
      r: 1,
      status: JourneyStatus.active,
      totalQuests: 3,
      completedQuests: 2,
    ),
  ];
}