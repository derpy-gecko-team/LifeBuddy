import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/buddy/data/buddy_repository.dart';
import 'package:lifebuddy/guildhall/data/quest_repository.dart';
import 'package:lifebuddy/home_shell.dart';
import 'package:lifebuddy/intro/intro_page.dart';
import 'package:lifebuddy/pages/login_page.dart';
import 'package:material_ui/material_ui.dart';

/// The app's front door. What the user sees depends on two things:
///
///   intro not finished, or saved session still being checked -> intro
///   no session                                               -> login
///   session                                                  -> the app
///
/// The intro plays once per launch. Logging in, logging out (auth.logout())
/// and an expired token (401) only change `auth.session`; nothing else needs
/// to navigate.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth, this.quests, this.buddy});

  final AuthRepository auth;

  final QuestRepository? quests;

  final BuddyRepository? buddy;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _sessionChecked = false;
  bool _introDone = false;

  @override
  void initState() {
    super.initState();
    widget.auth.session.addListener(_onSessionChanged);
    _restore();
  }

  Future<void> _restore() async {
    await widget.auth.restoreSession();
    if (mounted) setState(() => _sessionChecked = true);
  }

  void _onSessionChanged() {
    // Logged out (button or expired token): close any screens pushed on top,
    // otherwise the login would sit hidden underneath them.
    if (widget.auth.session.value == null && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    widget.auth.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: widget.auth.session,
      builder: (context, session, _) {
        final Widget page = (!_introDone || !_sessionChecked)
            ? IntroPage(
                key: const ValueKey('intro'),
                onFinished: () {
                  if (mounted) setState(() => _introDone = true);
                },
              )
            : session == null
                ? LoginPage(key: const ValueKey('login'), auth: widget.auth)
                : HomeShell(key: const ValueKey('home'), quests: widget.quests, buddy: widget.buddy);

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          // Only the app fades in. The intro and the login share the same
          // background, so swapping them needs no transition at all.
          transitionBuilder: (child, animation) =>
              child.key == const ValueKey('home')
                  ? FadeTransition(opacity: animation, child: child)
                  : child,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, if (current != null) current],
          ),
          child: page,
        );
      },
    );
  }
}