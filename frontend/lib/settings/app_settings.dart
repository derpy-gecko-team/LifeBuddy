import 'package:flutter/foundation.dart';

/// The hero's preferences, kept on this device (see [SettingsStore]).
///
/// [haptics], [calmMotion] and [largeLettering] change the app as soon as
/// they are flipped. The reminder settings are only remembered for now: the
/// app cannot send notifications yet.
@immutable
class AppSettings {
  const AppSettings({
    this.haptics = true,
    this.calmMotion = false,
    this.largeLettering = false,
    this.dailyNudge = false,
    this.nudgeMinute = 9 * 60,
    this.deadlineWarnings = true,
  });

  /// Buzz on taps, oaths and claimed bounties.
  final bool haptics;

  /// Turn off the app's own animations (quest cards swaying, seals breaking,
  /// the board title being drawn). Same effect as the system setting.
  final bool calmMotion;

  /// Write everything a little larger.
  final bool largeLettering;

  /// A nudge each day to look at the board.
  final bool dailyNudge;

  /// When the daily nudge comes, in minutes after midnight.
  final int nudgeMinute;

  /// A warning the day before a quest's deadline.
  final bool deadlineWarnings;

  static const lettering = 1.15;

  AppSettings copyWith({
    bool? haptics,
    bool? calmMotion,
    bool? largeLettering,
    bool? dailyNudge,
    int? nudgeMinute,
    bool? deadlineWarnings,
  }) =>
      AppSettings(
        haptics: haptics ?? this.haptics,
        calmMotion: calmMotion ?? this.calmMotion,
        largeLettering: largeLettering ?? this.largeLettering,
        dailyNudge: dailyNudge ?? this.dailyNudge,
        nudgeMinute: nudgeMinute ?? this.nudgeMinute,
        deadlineWarnings: deadlineWarnings ?? this.deadlineWarnings,
      );

  Map<String, Object> toJson() => {
        'haptics': haptics,
        'calmMotion': calmMotion,
        'largeLettering': largeLettering,
        'dailyNudge': dailyNudge,
        'nudgeMinute': nudgeMinute,
        'deadlineWarnings': deadlineWarnings,
      };

  /// Lenient: a missing or mistyped field keeps its default, so settings
  /// saved by an older version of the app still load.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const d = AppSettings();
    bool flag(String key, bool fallback) => json[key] is bool ? json[key] as bool : fallback;
    final minute = json['nudgeMinute'];
    return AppSettings(
      haptics: flag('haptics', d.haptics),
      calmMotion: flag('calmMotion', d.calmMotion),
      largeLettering: flag('largeLettering', d.largeLettering),
      dailyNudge: flag('dailyNudge', d.dailyNudge),
      nudgeMinute: minute is int && minute >= 0 && minute < 24 * 60 ? minute : d.nudgeMinute,
      deadlineWarnings: flag('deadlineWarnings', d.deadlineWarnings),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.haptics == haptics &&
      other.calmMotion == calmMotion &&
      other.largeLettering == largeLettering &&
      other.dailyNudge == dailyNudge &&
      other.nudgeMinute == nudgeMinute &&
      other.deadlineWarnings == deadlineWarnings;

  @override
  int get hashCode => Object.hash(haptics, calmMotion, largeLettering, dailyNudge, nudgeMinute, deadlineWarnings);
}
