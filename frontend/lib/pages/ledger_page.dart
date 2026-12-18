import 'package:material_ui/material_ui.dart';

import '../auth/auth_scope.dart';
import '../auth/auth_session.dart';
import '../bazaar/state/bazaar_controller.dart';
import '../guildhall/data/mock_quest_repository.dart';
import '../guildhall/data/models.dart';
import '../guildhall/data/quest_repository.dart';
import '../guildhall/theme/guild_theme.dart';
import '../guildhall/widgets/notice_route.dart';
import '../ledger/data/guild_card.dart';
import '../ledger/data/honours.dart';
import '../ledger/pages/edit_card_page.dart';
import '../ledger/pages/honours_page.dart';
import '../ledger/pages/ledger_home_page.dart';
import '../ledger/state/ledger_controller.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_store.dart';
import 'bazaar_page.dart';

/// The Ledger tab: the hero's profile, honours and preferences.
class LedgerPage extends StatefulWidget {
  const LedgerPage({super.key, this.quests, this.bazaar, this.settings, this.onOpenBazaar});

  /// Where the hero's standing is read from. A mock board without one.
  final QuestRepository? quests;

  /// What the hero wears on their guild card. The app's shared Bazaar if
  /// not given.
  final BazaarController? bazaar;

  /// The app's preferences. Taken from [SettingsScope] if not given.
  final SettingsController? settings;

  final VoidCallback? onOpenBazaar;

  @override
  State<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends State<LedgerPage> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  late final LedgerController _ledger = LedgerController(
    widget.quests ?? MockQuestRepository(),
    beforeFirstLoad: GuildText.preload,
  );

  late final BazaarController? _bazaar = widget.bazaar ?? BazaarScope.maybeOf(context);

  /// Only when nothing above provides the settings (tests, previews).
  SettingsController? _ownSettings;

  /// What the Honours page shows, kept in step with the Ledger.
  final _honours = ValueNotifier<List<Honour>?>(null);
  final _hero = ValueNotifier<HeroProgress?>(null);

  bool _wasVisible = false;

  /// Stands in for the session when nobody is logged in.
  final _noSession = ValueNotifier<AuthSession?>(null);

  @override
  void initState() {
    super.initState();
    _ledger.addListener(_recount);
    _bazaar?.addListener(_recount);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The tab bar keeps this page alive while other tabs show. Coming back
    // to it is when quests may have been fulfilled meanwhile.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_wasVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ledger.load();
      });
    }
    _wasVisible = visible;
  }

  @override
  void dispose() {
    _ledger.removeListener(_recount);
    _bazaar?.removeListener(_recount);
    _ledger.dispose();
    _ownSettings?.dispose();
    _honours.dispose();
    _hero.dispose();
    _noSession.dispose();
    super.dispose();
  }

  void _recount() {
    final hall = _ledger.hall;
    _hero.value = hall?.hero;
    _honours.value = hall == null ? null : honoursFor(Deeds.count(hall, bazaar: _bazaar?.data));
  }

  void _openHonours() {
    _navigatorKey.currentState!.push(PlaqueRoute<void>(builder: (_) => HonoursPage(honours: _honours)));
  }

  void _editCard(String name) {
    final bazaar = _bazaar;
    if (bazaar == null) return;
    _navigatorKey.currentState!.push(
      PlaqueRoute<void>(
        builder: (_) => EditCardPage(
          name: name,
          bazaar: bazaar,
          hero: _hero,
          onOpenBazaar: widget.onOpenBazaar,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings ??
        SettingsScope.maybeOf(context) ??
        (_ownSettings ??= SettingsController(MemorySettingsStore()));
    final auth = AuthScope.maybeOf(context);

    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: _navigatorKey,
        onGenerateInitialRoutes: (_, _) => [
          MaterialPageRoute<void>(
            builder: (_) => ValueListenableBuilder(
              valueListenable: auth?.session ?? _noSession,
              builder: (context, session, _) {
                final name = session?.username ?? GuildCard.stranger;
                return LedgerHomePage(
                  ledger: _ledger,
                  settings: settings,
                  bazaar: _bazaar,
                  name: name,
                  onOpenHonours: _openHonours,
                  onEditCard: () => _editCard(name),
                  onLogOut: session == null ? null : auth!.logout,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
