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
import 'package:lifebuddy/map/data/map_repository.dart';
import 'package:lifebuddy/map/state/map_controller.dart';
import 'package:lifebuddy/map/data/mock_map_repository.dart';
import 'package:lifebuddy/map/state/map_scope.dart';

import 'bazaar/data/mock_bazaar_repository.dart';
import 'bazaar/state/bazaar_controller.dart';
import 'buddy/active_buddy.dart';
import 'buddy/data/api_buddy_repository.dart';
import 'buddy/data/buddy_repository.dart';
import 'guildhall/data/api_quest_repository.dart';
import 'guildhall/data/quest_repository.dart';
import 'guildhall/theme/guild_theme.dart';
import 'pages/bazaar_page.dart';
import 'settings/settings_controller.dart';
import 'settings/settings_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the intro video before the first frame, so it is ready when the intro appears.
  IntroVideo.preload();

  const useMockMap = bool.fromEnvironment('MOCK_MAP');
  
  late final AuthRepository auth;
  final dio = createDio(
    readToken: () async => auth.token,
    onUnauthorized: () => auth.logout(),
  );
  auth = AuthRepository(api: AuthApi(dio), store: SecureSessionStore());
  runApp(LifeBuddyApp(
    auth: auth,
    mapRepository: useMockMap ? MockMapRepository() : ApiMapRepository(dio),
    quests: ApiQuestRepository(dio),
    buddy: ApiBuddyRepository(dio),
  ));
}
  
/// Developer shortcut: skip the login and open straight on one tab.
///
///     flutter run --dart-define=START_TAB=buddy
///     flutter run --dart-define-from-file=.env --dart-define=MOCK_MAP=true --dart-define=START_TAB=buddy
///
/// Empty unless that flag is passed, so a normal build still starts at the login.
const _startTab = String.fromEnvironment('START_TAB');

/// Developer shortcut: start with a chest of Bazaar wares and an outfit on, to
/// see the cabin dressed. The Bazaar is still a mock, so this is all it takes.
///
///     flutter run --dart-define=START_TAB=cabin --dart-define=WARDROBE=true
const _wardrobe = bool.fromEnvironment('WARDROBE');

class LifeBuddyApp extends StatefulWidget {
  const LifeBuddyApp({super.key, required this.auth, required this.mapRepository, this.quests, this.buddy, this.settings});

  final AuthRepository auth;
  final MapRepository mapRepository;

  final QuestRepository? quests;

  final BuddyRepository? buddy;

  /// Where the hero's preferences are kept. On the device if not given.
  final SettingsStore? settings;

  @override
  State<LifeBuddyApp> createState() => _LifeBuddyAppState();
}

class _LifeBuddyAppState extends State<LifeBuddyApp> {
  
  late final BazaarController _bazaar = BazaarController(
    _wardrobe ? MockBazaarRepository.wardrobe() : MockBazaarRepository(),
    beforeFirstLoad: GuildText.preload,
  )..load();

  late final MapController _map = MapController(
    widget.mapRepository,
    session: widget.auth.session,
  );

  // Loaded at start-up; until then the defaults apply.
  late final SettingsController _settings = SettingsController(
    widget.settings ?? DeviceSettingsStore(),
  )..load();

  @override
  void dispose() {
    _settings.dispose();
    _bazaar.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LifeBuddy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Above the root navigator, so every screen (and the login) sees the same Bazaar and guide.
      builder: (context, child) => SettingsScope(
        controller: _settings,
        child: SettingsApplier(
          child: AuthScope(
            auth: widget.auth,
            child: MapScope(
              controller: _map,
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
          ),
        ),
      ),
      home: _startTab.isEmpty ? AuthGate(auth: widget.auth, quests: widget.quests, buddy: widget.buddy) : const HomeShell(initialTab: _startTab),
    );
  }
}
