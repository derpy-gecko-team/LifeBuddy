import 'package:lifebuddy/auth/auth_api.dart';
import 'package:lifebuddy/auth/auth_gate.dart';
import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:lifebuddy/auth/auth_scope.dart';
import 'package:lifebuddy/auth/session_store.dart';
import 'package:lifebuddy/core/api_client.dart';
import 'package:lifebuddy/intro/intro_video.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lifebuddy/home_shell.dart';
import 'package:lifebuddy/theme/app_theme.dart';

import 'bazaar/data/mock_bazaar_repository.dart';
import 'bazaar/state/bazaar_controller.dart';
import 'buddy/active_buddy.dart';
import 'guildhall/data/api_quest_repository.dart';
import 'guildhall/data/quest_repository.dart';
import 'guildhall/theme/guild_theme.dart';
import 'pages/bazaar_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the intro video before the first frame, so it is ready when the intro appears.
  IntroVideo.preload();
  
  late final AuthRepository auth;
  final dio = createDio(
    readToken: () async => auth.token,
    onUnauthorized: () => auth.logout(),
  );
  auth = AuthRepository(api: AuthApi(dio), store: SecureSessionStore());
  runApp(LifeBuddyApp(auth: auth, quests: ApiQuestRepository(dio)));
}
  
/// Developer shortcut: skip the login and open straight on one tab.
///
///     flutter run --dart-define=START_TAB=buddy
///
/// Empty unless that flag is passed, so a normal build still starts at the login.
const _startTab = String.fromEnvironment('START_TAB');

class LifeBuddyApp extends StatefulWidget {
  const LifeBuddyApp({super.key, required this.auth, this.quests});

  final AuthRepository auth;

  /// The Guild Hall's quests. The server's in the real app; left out (tests,
  /// the START_TAB shortcut, which has no login) the hall uses its mock.
  final QuestRepository? quests;

  @override
  State<LifeBuddyApp> createState() => _LifeBuddyAppState();
}

class _LifeBuddyAppState extends State<LifeBuddyApp> {
  
  late final BazaarController _bazaar = BazaarController(
    MockBazaarRepository(),
    beforeFirstLoad: GuildText.preload,
  )..load();

  @override
  void dispose() {
    _bazaar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LifeBuddy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Above the root navigator, so every screen (and the login) sees the same Bazaar and guide.
      builder: (context, child) => AuthScope(
        auth: widget.auth,
        child: BazaarScope(
          controller: _bazaar,
          child: ListenableBuilder(
            listenable: _bazaar,
            builder: (context, child) => ActiveBuddy(
              look: BuddyLook.forWare(_bazaar.activeBuddyId),
              child: child!,
            ),
            child: child,
          ),
        ),
      ),
      home: _startTab.isEmpty ? AuthGate(auth: widget.auth, quests: widget.quests) : const HomeShell(initialTab: _startTab),
    );
  }
}
