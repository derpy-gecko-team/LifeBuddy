import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/home_shell.dart';
import 'package:lifebuddy/pages/login_page.dart';
import 'package:material_ui/material_ui.dart';

/// The app's front door. What the user sees depends only on the session:
///
///   still checking the saved session -> intro placeholder
///   no session                       -> login
///   session                          -> the app
///
/// Logging in, logging out (auth.logout()) and an expired token (401) all just
/// change `auth.session`. Nothing else needs to navigate.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    widget.auth.session.addListener(_onSessionChanged);
    _restore();
  }

  Future<void> _restore() async {
    await widget.auth.restoreSession();
    if (mounted) setState(() => _restoring = false);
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
        final Widget page = _restoring
            ? const _IntroPlaceholder(key: ValueKey('intro'))
            : session == null
                ? LoginPage(key: const ValueKey('login'), auth: widget.auth)
                : const HomeShell(key: ValueKey('home'));

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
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

/// Stand-in for the animated intro. Shown while the saved session is checked.
class _IntroPlaceholder extends StatelessWidget {
  const _IntroPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('<animated intro>')));
  }
}