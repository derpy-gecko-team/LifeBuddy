/// Compile-time settings, passed with `--dart-define-from-file=.env`
abstract final class ApiConfig {
  /// Backend root, no trailing slash.
  /// 10.0.2.2 is the Android emulator's name for the host PC. A real phone
  /// needs the PC's local network IP, e.g. http://192.168.1.50:8080.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}