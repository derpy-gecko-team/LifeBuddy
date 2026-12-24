import 'package:flutter/foundation.dart';
import 'package:lifebuddy/auth/auth_api.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/auth/session_store.dart';
import 'package:lifebuddy/core/api_exception.dart';


/// login() and register() return an error message to show, or null on
/// success, which is exactly what LoginForm's callbacks expect.
class AuthRepository {
  AuthRepository({required AuthApi api, required SessionStore store})
      : _api = api,
        _store = store;

  final AuthApi _api;
  final SessionStore _store;
  final ValueNotifier<AuthSession?> _session = ValueNotifier(null);

  /// The logged-in session, or null. Listen to it to react to login/logout.
  ValueListenable<AuthSession?> get session => _session;

  /// Kept in memory, so requests don't hit secure storage every time.
  String? get token => _session.value?.token;

  /// Call once at start-up. Loads a saved session; an expired one is
  /// discarded. Returns true if the user is logged in.
  Future<bool> restoreSession() async {
    final saved = await _store.read();
    if (saved == null) return false;
    if (saved.isExpired) {
      await logout();
      return false;
    }
    _session.value = saved;
    return true;
  }

  Future<String?> login({required String identifier, required String password}) =>
    _authenticate(() => _api.login(identifier: identifier, password: password));

  Future<String?> register({
    required String username,
    required String email,
    required String password,
  }) =>
      _authenticate(
        () => _api.register(
          username: username,
          email: email,
          password: password,
        ),
      );

  /// Also used when the server answers 401 (expired token).
  Future<void> logout() async {
    _session.value = null;
    try {
      await _store.clear();
    } catch (_) {
      // Nothing useful to do; the in-memory session is already gone.
    }
  }

  Future<String?> _authenticate(Future<AuthSession> Function() call) async {
    try {
      final session = await call();
      _session.value = session;
      try {
        await _store.write(session);
      } catch (_) {
        // Logged in for this run; the user just logs in again next launch.
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}