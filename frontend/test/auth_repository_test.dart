import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifebuddy/auth/auth_api.dart';
import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/auth/session_store.dart';

class _MemoryStore implements SessionStore {
  AuthSession? saved;

  @override
  Future<AuthSession?> read() async => saved;

  @override
  Future<void> write(AuthSession session) async {
    saved = session;
  }

  @override
  Future<void> clear() async {
    saved = null;
  }
}

/// A token shaped like a JWT (header.payload.signature) with the given expiry.
/// Only the payload matters: the app just reads the `exp` claim.
String _jwtExpiringAt(DateTime expiry) {
  String part(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final exp = expiry.millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none'})}.${part({'exp': exp})}.signature';
}

AuthSession _session(String token) =>
    AuthSession(token: token, userId: 1, username: 'testhero');

void main() {
  late _MemoryStore store;
  late AuthRepository auth;

  setUp(() {
    store = _MemoryStore();
    // The API is never called in these tests, so a bare Dio is enough.
    auth = AuthRepository(api: AuthApi(Dio()), store: store);
  });

  test('no saved session: stays logged out', () async {
    expect(await auth.restoreSession(), isFalse);
    expect(auth.session.value, isNull);
  });

  test('a saved, unexpired session logs the user in', () async {
    final token = _jwtExpiringAt(DateTime.now().add(const Duration(hours: 1)));
    store.saved = _session(token);

    expect(await auth.restoreSession(), isTrue);
    expect(auth.token, token);
    expect(auth.session.value?.username, 'testhero');
  });

  test('an expired session is discarded and wiped from storage', () async {
    final past = DateTime.now().subtract(const Duration(hours: 1));
    store.saved = _session(_jwtExpiringAt(past));

    expect(await auth.restoreSession(), isFalse);
    expect(auth.session.value, isNull);
    expect(store.saved, isNull);
  });

  test('a token whose expiry cannot be read is kept (the server decides)',
      () async {
    store.saved = _session('not-a-jwt');

    expect(await auth.restoreSession(), isTrue);
  });

  test('logout clears the token everywhere and notifies listeners', () async {
    final future = DateTime.now().add(const Duration(hours: 1));
    store.saved = _session(_jwtExpiringAt(future));
    await auth.restoreSession();

    var notified = 0;
    auth.session.addListener(() => notified++);
    await auth.logout();

    expect(auth.token, isNull);
    expect(store.saved, isNull);
    expect(notified, 1);
  });
}