import 'package:flutter/foundation.dart';
import 'package:lifebuddy/core/api_exception.dart';
import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/data/map_repository.dart';

enum MapLoad { idle, loading, ready, failed }

/// Holds the user's map and how loading it went.
///
/// - [state] is [MapLoad.failed] only when there is nothing to show. If a
///   refresh fails while tiles are on screen, they stay and [error] is set.
/// - Pass the auth session as [session]: when it becomes null (logout) the
///   map is wiped, so the next user never sees the previous user's tiles.
class MapController extends ChangeNotifier {
  MapController(this._repository, {ValueListenable<Object?>? session})
      : _session = session {
    _session?.addListener(_onSessionChanged);
  }

  final MapRepository _repository;
  final ValueListenable<Object?>? _session;

  MapLoad _state = MapLoad.idle;
  List<HexTile> _tiles = const [];
  String? _error;
  bool _refreshing = false;
  DateTime? _loadedAt;
  int _generation = 0; // bumped by clear(), so late answers can be ignored
  bool _disposed = false;

  MapLoad get state => _state;
  List<HexTile> get tiles => _tiles;
  String? get error => _error;

  /// True while a refresh runs over tiles that are already on screen.
  bool get isRefreshing => _refreshing;

  /// Fetches the map. Also serves as "refresh".
  Future<void> load() async {
    if (_refreshing || _state == MapLoad.loading) return;

    final generation = _generation;
    if (_tiles.isEmpty) {
      _state = MapLoad.loading;
    } else {
      _refreshing = true;
    }
    _error = null;
    notifyListeners();

    try {
      final tiles = await _repository.fetchMap();
      if (_isStale(generation)) return;
      _tiles = tiles;
      _state = MapLoad.ready;
      _loadedAt = DateTime.now();
    } catch (e) {
      if (_isStale(generation)) return;
      _error = e is ApiException
          ? e.message
          : 'Something went wrong. Please try again.';
      _state = _tiles.isEmpty ? MapLoad.failed : MapLoad.ready;
    }
    _refreshing = false;
    notifyListeners();
  }

  /// Fetches only if nothing was loaded yet or the data is older than
  /// [maxAge]. Called whenever the Map tab comes into view.
  Future<void> refreshIfStale({
    Duration maxAge = const Duration(seconds: 20),
  }) {
    final at = _loadedAt;
    final stale = at == null || DateTime.now().difference(at) > maxAge;
    return stale ? load() : Future.value();
  }

  /// Forgets everything (logout).
  void clear() {
    _generation++;
    _state = MapLoad.idle;
    _tiles = const [];
    _error = null;
    _refreshing = false;
    _loadedAt = null;
    notifyListeners();
  }

  bool _isStale(int generation) => _disposed || generation != _generation;

  void _onSessionChanged() {
    if (_session?.value == null) clear();
  }

  @override
  void dispose() {
    _disposed = true;
    _session?.removeListener(_onSessionChanged);
    super.dispose();
  }
}