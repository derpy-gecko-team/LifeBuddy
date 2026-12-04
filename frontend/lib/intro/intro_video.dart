import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:video_player/video_player.dart';

/// Loads the intro video before the first screen is drawn, so the intro starts
/// the moment the app appears instead of waiting for the video to load.
abstract final class IntroVideo {
  static const asset = 'assets/videos/wizard.mp4';

  static VideoPlayerController? _preloaded;

  static VideoPlayerController create() => VideoPlayerController.asset(
        asset,
        // Muted playback must not interrupt the user's music.
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

  /// Initializes and mutes [controller]. Throws if that takes longer than
  /// [timeout] or the video can't be played.
  static Future<void> prepare(
    VideoPlayerController controller, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    await controller.initialize().timeout(timeout);
    await controller.setVolume(0);
  }

  /// Call from main() after WidgetsFlutterBinding.ensureInitialized().
  /// Never throws, and waits at most ~1.5 s. If it fails, the intro simply
  /// loads the video itself.
  static Future<void> preload() async {
    final controller = create();
    try {
      await prepare(controller, timeout: const Duration(milliseconds: 1500));
      _preloaded = controller;
    } catch (error) {
      debugPrint('Intro video preload failed: $error');
      unawaited(controller.dispose());
    }
  }

  /// Hands over the preloaded controller (once), or null if there is none.
  static VideoPlayerController? take() {
    final controller = _preloaded;
    _preloaded = null;
    return controller;
  }
}