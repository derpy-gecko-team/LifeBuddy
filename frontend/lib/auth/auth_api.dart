import 'package:dio/dio.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/core/api_exception.dart';

/// The two public endpoints of AuthController. Throws [ApiException].
class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  /// POST /api/auth/login (LoginRequestDTO: email, password)
  Future<AuthSession> login({
  required String identifier,
  required String password,
}) =>
    _post(
      '/api/auth/login',
      {'identifier': identifier, 'password': password},
      // Same wording for both: never reveal which part was wrong.
      messages: const {
        401: 'Wrong email/username or password.',
        403: 'Wrong email/username or password.',
      },
    );

  /// POST /api/auth/register (RegisterRequestDTO: username, email, password)
  Future<AuthSession> register({
    required String username,
    required String email,
    required String password,
  }) =>
      _post(
        '/api/auth/register',
        {'username': username, 'email': email, 'password': password},
        messages: const {
          409: 'That email or username is already taken.',
        },
      );

  /// [messages] overrides the generic wording for specific status codes.
  Future<AuthSession> _post(
    String path,
    Map<String, dynamic> body, {
    Map<int, String> messages = const {},
  }) async {
    try {
      final response = await _dio.post<dynamic>(path, data: body);
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException('Unexpected answer from the server.');
      }
      return AuthSession.fromJson(data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final custom = messages[status];
      throw custom != null
          ? ApiException(custom, statusCode: status)
          : ApiException.fromDio(e);
    } on ApiException {
      rethrow;
    } catch (_) {
      // The JSON was missing a field or had the wrong type.
      throw const ApiException('Unexpected answer from the server.');
    }
  }
}