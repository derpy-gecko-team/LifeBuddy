import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:lifebuddy/intro/intro_video.dart';
import 'package:lifebuddy/intro/wizard_phrases.dart';
import 'package:lifebuddy/theme/app_assets.dart';
import 'package:lifebuddy/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// The start-up screen: the wizard raises his staff and says one phrase.
///
/// The video is full screen and has the login background baked into it. Under
/// it sits the very same background image, so when the video fades out at the
/// end only the wizard disappears, and the login page can start zooming
/// straight away on an identical picture.
///
/// Calls [onFinished] once, when the fade-out is over. A tap skips ahead to the
/// fade-out. If the video can't be played, the phrase still shows, so the intro
/// can never block the app.
class IntroPage extends StatefulWidget {
  const IntroPage({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage>
    with SingleTickerProviderStateMixin {
  // --- Tune these by eye ---
  /// When the wizard "starts talking", counted from the first video frame.
  static const _talkAt = Duration(milliseconds: 900);

  /// The caption fades in over this long, then the letters start.
  static const _popTime = Duration(milliseconds: 250);

  /// Time per letter.
  static const _perLetter = Duration(milliseconds: 30);

  /// Pause after the last letter, so the phrase can be read.
  static const _readTime = Duration(milliseconds: 1500);

  /// The video fades in over this long (hides the first frame being drawn).
  static const _videoFadeInTime = Duration(milliseconds: 200);

  /// The wizard and the caption fade out over this long at the end.
  static const _fadeOutTime = Duration(milliseconds: 400);

  /// Never shorter than this (the video is 2 s).
  static const _minTotal = Duration(milliseconds: 2800);

  /// Where the caption sits: x and y from -1 (left, top) to 1 (right, bottom).
  static const _captionAlignment = Alignment(0, 0.6);
  // -------------------------

  late final String _phrase =
      wizardPhrases[Random().nextInt(wizardPhrases.length)];
  late final String _quote = '“$_phrase”';

  late final AnimationController _timeline;
  late final double _fadeStart;
  late final Animation<double> _captionIn;
  late final Animation<Offset> _captionRise;
  late final Animation<double> _typed;
  late final Animation<double> _videoIn;
  late final Animation<double> _fadeOut;

  VideoPlayerController? _video;
  bool _started = false;
  bool _finished = false;
  bool _loggedVideoError = false;

  @override
  void initState() {
    super.initState();

    final talk = _talkAt.inMilliseconds;
    final pop = _popTime.inMilliseconds;
    final typing = _perLetter.inMilliseconds * _quote.length;
    final fade = _fadeOutTime.inMilliseconds;
    final total = max(
      _minTotal.inMilliseconds,
      talk + pop + typing + _readTime.inMilliseconds + fade,
    );
    double at(int ms) => ms / total;
    _fadeStart = at(total - fade);

    // One timeline drives everything, and its end ends the intro.
    _timeline = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });

    _captionIn = CurvedAnimation(
      parent: _timeline,
      curve: Interval(at(talk), at(talk + pop), curve: Curves.easeOut),
    );
    _captionRise = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(_captionIn);
    _typed = CurvedAnimation(
      parent: _timeline,
      curve: Interval(at(talk + pop), at(talk + pop + typing)),
    );
    _fadeOut = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _timeline,
        curve: Interval(_fadeStart, 1, curve: Curves.easeIn),
      ),
    );
    _videoIn = CurvedAnimation(
      parent: _timeline,
      curve: Interval(
        0,
        at(_videoFadeInTime.inMilliseconds),
        curve: Curves.easeOut,
      ),
    );

    // Loaded in main(): already there for the very first frame, no gap.
    _video = IntroVideo.take();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Needs the context (image cache), so it can't run in initState.
    if (_started) return;
    _started = true;
    _start();
  }

  /// Plays the video and starts the timeline together, so the phrase is timed
  /// against the real first frame. If main() didn't preload the video (or that
  /// failed), it is loaded here instead.
  Future<void> _start() async {
    // Warm up the shared background so it is ready when the wizard fades.
    unawaited(
      precacheImage(AppAssets.loginBackground, context).catchError((_) {}),
    );

    final preloaded = _video;
    final controller = preloaded ?? IntroVideo.create();
    // Some codec problems only show up while playing, not on initialize().
    controller.addListener(() {
      final error = controller.value.errorDescription;
      if (error != null && !_loggedVideoError) {
        _loggedVideoError = true;
        debugPrint('Intro video error: $error');
      }
    });

    try {
      if (preloaded == null) {
        await IntroVideo.prepare(controller);
        if (!mounted) {
          unawaited(controller.dispose());
          return;
        }
        setState(() => _video = controller);
      }
      await controller.play();
    } catch (error) {
      // Missing file, unsupported codec, slow device: go on without the video.
      debugPrint('Intro video failed: $error');
      if (mounted) setState(() => _video = null);
      unawaited(controller.dispose());
    }
    if (mounted && !_finished) _timeline.forward();
  }

  /// Tap: jump to the end of the phrase and fade out right away.
  void _skip() {
    if (_finished) return;
    if (_timeline.value < _fadeStart) _timeline.value = _fadeStart;
    _timeline.forward();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _timeline.dispose();
    unawaited(_video?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    final textStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.parchmentLight,
          fontStyle: FontStyle.italic,
          height: 1.35,
        );

    return Scaffold(
      backgroundColor: AppColors.parchment,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The same picture the login page uses.
            Image(image: AppAssets.loginBackground, fit: BoxFit.cover),
            if (video != null)
              FadeTransition(
                opacity: _fadeOut,
                child: FadeTransition(
                  opacity: _videoIn,
                  child: _FullScreenVideo(video),
                ),
              ),
            SafeArea(
              child: Align(
                alignment: _captionAlignment,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: FadeTransition(
                    opacity: _fadeOut,
                    child: FadeTransition(
                      opacity: _captionIn,
                      child: SlideTransition(
                        position: _captionRise,
                        child: _Caption(
                          child: Semantics(
                            label: _phrase,
                            excludeSemantics: true,
                            child: AnimatedBuilder(
                              animation: _typed,
                              builder: (context, _) => _typedText(textStyle),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The letters typed so far are visible; the rest is laid out but
  /// transparent, so the box never changes size while it types.
  Widget _typedText(TextStyle? style) {
    final count = min(_quote.length, max(0, (_typed.value * _quote.length).floor()));
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: _quote.substring(0, count)),
          TextSpan(
            text: _quote.substring(count),
            style: const TextStyle(color: Colors.transparent),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}

/// A padded, near-black box for the wizard's words.
class _Caption extends StatelessWidget {
  const _Caption({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.night.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          child: child,
        ),
      ),
    );
  }
}

/// Fills the screen with the video, cropping like BoxFit.cover (the same
/// framing the background image gets).
class _FullScreenVideo extends StatelessWidget {
  const _FullScreenVideo(this.controller);

  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final size = controller.value.size;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: VideoPlayer(controller),
        ),
      ),
    );
  }
}