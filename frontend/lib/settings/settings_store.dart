import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

/// Where [AppSettings] are kept. On the device for now; once the backend
/// has a settings endpoint, an API store can take this one's place.
abstract interface class SettingsStore {
  /// The saved settings, or null if none were ever saved.
  Future<AppSettings?> read();

  Future<void> write(AppSettings settings);
}

/// Keeps the settings in the phone's shared preferences, as one JSON string.
class DeviceSettingsStore implements SettingsStore {
  DeviceSettingsStore([SharedPreferencesAsync? prefs]) : _given = prefs;

  final SharedPreferencesAsync? _given;

  // Made on first use, not up front: where there is no plugin (widget tests)
  // the constructor throws, and the controller then keeps the defaults.
  late final SharedPreferencesAsync _prefs = _given ?? SharedPreferencesAsync();

  static const _key = 'lifebuddy.settings.v1';

  @override
  Future<AppSettings?> read() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return null;
    final json = jsonDecode(raw);
    return json is Map<String, dynamic> ? AppSettings.fromJson(json) : null;
  }

  @override
  Future<void> write(AppSettings settings) => _prefs.setString(_key, jsonEncode(settings.toJson()));
}

/// Forgets everything when the app closes. For tests.
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this.saved]);

  AppSettings? saved;

  @override
  Future<AppSettings?> read() async => saved;

  @override
  Future<void> write(AppSettings settings) async => saved = settings;
}
