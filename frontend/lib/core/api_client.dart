import 'package:dio/dio.dart';
import 'package:lifebuddy/core/api_config.dart';

/// Builds the one Dio instance the whole app shares.
///
/// - [readToken] supplies the JWT; it is attached to every call except
///   /api/auth/* (login and register need no token).
/// - [onUnauthorized] fires when a protected call answers 401, meaning the
///   token expired or was rejected. There is no refresh token, so the app
///   should send the user back to the login page.
Dio createDio({
  required Future<String?> Function() readToken,
  void Function()? onUnauthorized,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    ),
  );

  bool isAuthCall(RequestOptions options) =>
      options.path.startsWith('/api/auth/');

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!isAuthCall(options)) {
          final token = await readToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
        handler.next(options);
      },
      onError: (error, handler) {
        final expired = error.response?.statusCode == 401 &&
            !isAuthCall(error.requestOptions);
        if (expired) onUnauthorized?.call();
        handler.next(error);
      },
    ),
  );

  return dio;
}