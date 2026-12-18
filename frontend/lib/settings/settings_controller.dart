import 'package:material_ui/material_ui.dart';

import '../core/haptics.dart';
import 'app_settings.dart';
import 'settings_store.dart';

/// Holds the hero's preferences for the whole app. Changes show at once and
/// are saved in the background; a failed save keeps the change for this run.
class SettingsController extends ChangeNotifier {
  SettingsController(this._store);

  final SettingsStore _store;

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  Future<void> load() async {
    try {
      final saved = await _store.read();
      if (saved != null) _apply(saved);
    } catch (_) {
      // Unreadable settings: start from the defaults.
    }
  }

  Future<void> update(AppSettings Function(AppSettings current) change) async {
    final next = change(_settings);
    if (next == _settings) return;
    _apply(next);
    try {
      await _store.write(next);
    } catch (_) {
      // Kept for this run; the hero sets it again after a restart.
    }
  }

  void _apply(AppSettings settings) {
    _settings = settings;
    Haptics.enabled = settings.haptics;
    notifyListeners();
  }
}

/// Makes the [SettingsController] reachable from any screen, and applies the
/// settings that change how the whole app looks and moves.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({super.key, required SettingsController controller, required super.child})
      : super(notifier: controller);

  /// Rebuilds the caller when a setting changes.
  static SettingsController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()?.notifier;
}

/// Puts [AppSettings.calmMotion] and [AppSettings.largeLettering] into the
/// [MediaQuery], where every screen already looks for them.
class SettingsApplier extends StatelessWidget {
  const SettingsApplier({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.maybeOf(context)?.settings;
    if (settings == null || (!settings.calmMotion && !settings.largeLettering)) return child;
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        disableAnimations: media.disableAnimations || settings.calmMotion,
        textScaler: settings.largeLettering
            ? _Scaled(media.textScaler, AppSettings.lettering)
            : media.textScaler,
      ),
      child: child,
    );
  }
}

/// The system's text scaling, times a little more.
class _Scaled extends TextScaler {
  const _Scaled(this.base, this.factor);

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  // ignore: deprecated_member_use
  @override
  double get textScaleFactor => base.scale(14) / 14 * factor;

  @override
  bool operator ==(Object other) => other is _Scaled && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}
