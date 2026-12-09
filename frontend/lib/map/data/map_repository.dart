import 'package:dio/dio.dart';
import 'package:lifebuddy/core/api_exception.dart';
import 'package:lifebuddy/map/data/hex_tile.dart';

/// Where the map comes from. Throws [ApiException] on failure.
abstract interface class MapRepository {
  Future<List<HexTile>> fetchMap();
}

/// The real backend: GET returns every tile of the logged-in user's map.
class ApiMapRepository implements MapRepository {
  ApiMapRepository(this._dio);

  final Dio _dio;

  /// TODO(backend): confirm. This is a guess; the real path is the
  /// controller's @RequestMapping value.
  static const _path = '/api/map';

  @override
  Future<List<HexTile>> fetchMap() async {
    try {
      final response = await _dio.get<dynamic>(_path);
      final data = response.data;
      if (data is! List) {
        throw const ApiException('Unexpected answer from the server.');
      }
      return [
        for (final item in data) HexTile.fromJson(item as Map<String, dynamic>),
      ];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      // A tile had a missing field or the wrong type.
      throw const ApiException('Unexpected answer from the server.');
    }
  }
}