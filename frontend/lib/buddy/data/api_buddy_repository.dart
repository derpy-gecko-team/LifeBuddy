import 'package:dio/dio.dart';

import '../../core/api_exception.dart';
import 'buddy_repository.dart';
import 'models.dart';

/// Talks to the server's guide: `POST /api/guide/interact`.
///
/// The bearer token is added by the shared Dio client (see `createDio`).
class ApiBuddyRepository implements BuddyRepository {
  ApiBuddyRepository(this._dio);

  final Dio _dio;

  static const _path = '/api/guide/interact';

  /// The server asks a language model before it answers, and gives that call
  /// up to 30 s (`ai.service.timeout`). The app-wide 20 s receive timeout
  /// would give up first, so this one call waits longer.
  static const replyTimeout = Duration(seconds: 45);

  @override
  Future<BuddyReply> interact(String userText) async {
    final text = userText.trim();
    if (text.isEmpty) throw BuddyException('Say something to your Buddy first.');
    if (text.length > BuddyRepository.maxMessageLength) {
      throw BuddyException('That is too long for one letter. Split it in two.');
    }

    final Response<dynamic> response;
    try {
      response = await _dio.post<dynamic>(
        _path,
        data: {'userText': text},
        options: Options(receiveTimeout: replyTimeout),
      );
    } on DioException catch (e) {
      throw BuddyException(ApiException.fromDio(e).message);
    }

    try {
      return BuddyReply.fromJson(response.data as Map<String, dynamic>);
    } catch (_) {
      throw BuddyException('Unexpected answer from the server.');
    }
  }
}
