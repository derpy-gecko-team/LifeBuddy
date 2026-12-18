import 'package:flutter/services.dart';

/// Every buzz in the app goes through here, so the hero can turn them all
/// off from the Ledger's preferences. Call these instead of [HapticFeedback].
abstract final class Haptics {
  /// Set by the settings controller; on until the saved settings say otherwise.
  static bool enabled = true;

  static Future<void> selectionClick() => enabled ? HapticFeedback.selectionClick() : Future.value();

  static Future<void> lightImpact() => enabled ? HapticFeedback.lightImpact() : Future.value();

  static Future<void> mediumImpact() => enabled ? HapticFeedback.mediumImpact() : Future.value();

  static Future<void> heavyImpact() => enabled ? HapticFeedback.heavyImpact() : Future.value();
}
