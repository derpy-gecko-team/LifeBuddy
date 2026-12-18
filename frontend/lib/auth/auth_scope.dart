import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Makes the [AuthRepository] reachable from any screen:
///
///     AuthScope.of(context).logout();
///
///     ValueListenableBuilder(
///       valueListenable: AuthScope.of(context).session,
///       builder: (context, session, _) => Text(session?.username ?? ''),
///     );
class AuthScope extends InheritedWidget {
  const AuthScope({super.key, required this.auth, required super.child});

  final AuthRepository auth;

  static AuthRepository of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope found above this context');
    return scope!.auth;
  }

  /// Null when there is no [AuthScope] above (tests, previews).
  static AuthRepository? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()?.auth;

  @override
  bool updateShouldNotify(AuthScope oldWidget) => auth != oldWidget.auth;
}