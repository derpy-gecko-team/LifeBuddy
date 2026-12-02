import 'package:dio/dio.dart';

/// An API failure carrying a message that is safe to show to the user.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  /// Generic wording by failure type. Specific calls (login, register) can
  /// override the message for particular status codes, see AuthApi.
  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          'The server is taking too long to answer. Please try again.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          "Can't reach the server. Check your connection and try again.",
        );
      case DioExceptionType.badResponse:
        return ApiException(_forStatus(status), statusCode: status);
      default:
        return const ApiException('Something went wrong. Please try again.');
    }
  }

  static String _forStatus(int? status) {
    if (status == 400 || status == 422) {
      return 'Please check your details and try again.';
    }
    if (status == 401 || status == 403) {
      return 'You are not allowed to do that.';
    }
    if (status != null && status >= 500) {
      return 'The server had a problem. Please try again in a moment.';
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}