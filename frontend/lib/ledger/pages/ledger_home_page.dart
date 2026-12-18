import 'package:material_ui/material_ui.dart';

import '../../bazaar/state/bazaar_controller.dart';
import '../../bazaar/theme/bazaar_assets.dart';
import '../../buddy/theme/buddy_theme.dart' show BuddyAssets;
import '../../guildhall/theme/guild_assets.dart';
import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/guild_feedback.dart';
import '../../guildhall/widgets/ornaments.dart';
import '../../settings/app_settings.dart';
import '../../settings/settings_controller.dart';
import '../data/guild_card.dart';
import '../data/honours.dart';
import '../state/ledger_controller.dart';
import '../theme/ledger_theme.dart';
import '../widgets/cabin.dart';
import '../widgets/hero_photo.dart';
import '../widgets/honour_rail.dart';
import '../widgets/ledger_sheet.dart';
import '../widgets/ledger_widgets.dart';
import 'honours_page.dart';

/// The hero's cabin, where they keep their ledger: an old photograph of them
/// and their companion with what they wear hung around it, their deeds, the
/// honours hung on a rail, and, further down, their preferences.
class LedgerHomePage extends StatefulWidget {
  const LedgerHomePage({
    super.key,
    required this.ledger,
    required this.settings,
    required this.name,
    required this.onOpenHonours,
    required this.onEditCard,
    this.bazaar,
    this.onLogOut,
  });

  final LedgerController ledger;
  final SettingsController settings;
  final BazaarController? bazaar;

  /// The hero's name, as they signed up.
  final String name;

  final VoidCallback onOpenHonours;
  final VoidCallback onEditCard;

  /// Ends the session. Without it (no one logged in) there is no log-out row.
  final Future<void> Function()? onLogOut;

  @override
  State<LedgerHomePage> createState() => _LedgerHomePageState();
}

class _LedgerHomePageState extends State<LedgerHomePage> {
  final _preferencesKey = GlobalKey();
  bool _titleDrawn = false;

  void _showPreferences() {
    final target = _preferencesKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 520),
      curve: GuildMotion.easeOut,
    );
  }

  Future<void> _logOut() async {
    final sure = await showGuildConfirm(
      context,
      title: 'Leave the cabin?',
      message: 'You will need your email and password to come back in. Your quests stay where they are.',
      confirmLabel: 'Log out',
      cancelLabel: 'Stay',
    );
    if (sure) await widget.onLogOut?.call();
  }

  Future<void> _pickNudgeTime(AppSettings settings) async {
    final picked = await showTimePicker(
      context: context,
      helpText: 'When should the nudge come?',
      initialTime: TimeOfDay(hour: settings.nudgeMinute ~/ 60, minute: settings.nudgeMinute % 60),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: GuildColors.brickDeep,
            onPrimary: GuildColors.cream,
            surface: GuildColors.vellum,
            onSurface: GuildColors.ink,
          ),
          timePickerTheme: const TimePickerThemeData(
            backgroundColor: GuildColors.vellum,
            dialBackgroundColor: GuildColors.parchment,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    widget.settings.update((s) => s.copyWith(nudgeMinute: picked.hour * 60 + picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    return CabinScaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([ledger, widget.settings, ?widget.bazaar]),
        builder: (context, _) {
          final hall = ledger.hall;
          final hero = hall?.hero;
          final bazaarData = widget.bazaar?.data;
          final card = GuildCard.of(widget.name, bazaarData);
          final deeds = hall == null ? null : Deeds.count(hall, bazaar: bazaarData);
          final honours = deeds == null ? null : honoursFor(deeds);

          return RefreshIndicator(
            color: CabinColors.brass,
            backgroundColor: CabinColors.woodDark,
            onRefresh: ledger.load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(GuildSpace.gutter, GuildSpace.md, GuildSpace.gutter, GuildSpace.huge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    drawTitle: !_titleDrawn,
                    onTitleDrawn: () => _titleDrawn = true,
                    onOpenPreferences: _showPreferences,
                  ),
                  const SizedBox(height: GuildSpace.lg),
                  RepaintBoundary(
                    child: HeroPhoto(card: card, hero: hero, onTap: widget.onEditCard),
                  ),
                  const SizedBox(height: GuildSpace.lg),
                  if (hero != null) Center(child: RankPlaque(hero: hero)),
                  const SizedBox(height: GuildSpace.lg),
                  Center(
                    child: GuildButton(label: 'Change your look', expand: false, onPressed: widget.onEditCard),
                  ),
                  const SizedBox(height: GuildSpace.huge),
                  const LedgerHeading('Deeds', art: GuildAssets.questSword),
                  const SizedBox(height: GuildSpace.md),
                  if (deeds == null || honours == null)
                    _Waiting(ledger: ledger)
                  else ...[
                    _Accounts(deeds: deeds),
                    const SizedBox(height: GuildSpace.huge),
                    LedgerHeading(
                      'Honours',
                      art: GuildAssets.badgeFlame,
                      trailing: GuildLink(label: 'See all', color: GuildColors.goldBright, onTap: widget.onOpenHonours),
                    ),
                    const SizedBox(height: GuildSpace.lg),
                    HonourRail(honours: nextHonours(honours), onTap: (h) => showHonour(context, h)),
                    const SizedBox(height: GuildSpace.md),
                    Center(
                      child: GuildLink(
                        label: _allHonours(honours),
                        color: GuildColors.goldBright,
                        onTap: widget.onOpenHonours,
                      ),
                    ),
                  ],
                  const SizedBox(height: GuildSpace.huge),
                  LedgerHeading('Preferences', key: _preferencesKey, art: BuddyAssets.quill),
                  const SizedBox(height: GuildSpace.md),
                  _Preferences(
                    settings: widget.settings,
                    name: widget.name,
                    onEditCard: widget.onEditCard,
                    onPickNudgeTime: _pickNudgeTime,
                    onLogOut: widget.onLogOut == null ? null : _logOut,
                  ),
                  const SizedBox(height: GuildSpace.xl),
                  Text(
                    'Preferences are kept on this phone.',
                    textAlign: TextAlign.center,
                    style: GuildText.aside(GuildType.sm, color: CabinColors.onWoodSoft),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _allHonours(List<Honour> honours) {
    final earned = honours.where((h) => h.earned).length;
    return earned == 0 ? 'See all ${honours.length} honours' : 'See all ${honours.length} honours ($earned earned)';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.drawTitle, required this.onTitleDrawn, required this.onOpenPreferences});

  final bool drawTitle;
  final VoidCallback onTitleDrawn;
  final VoidCallback onOpenPreferences;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Candle(height: 58),
            const SizedBox(width: GuildSpace.sm),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: LetteredTitle(
                    'Your Cabin',
                    size: GuildTitle.display,
                    drawIn: drawTitle,
                    onDrawn: onTitleDrawn,
                  ),
                ),
              ),
            ),
            const SizedBox(width: GuildSpace.md),
            BrassButton(semanticLabel: 'Preferences', onTap: onOpenPreferences, child: const CogGlyph(size: 24)),
          ],
        ),
        const SizedBox(height: GuildSpace.xs),
        Text(
          'Who you are to the guild, and what you have done.',
          style: GuildText.aside(GuildType.md, color: CabinColors.onWoodSoft),
        ),
      ],
    );
  }
}

/// While the standing is read, or when it could not be.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.ledger});

  final LedgerController ledger;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ledger.error != null && !ledger.loading
          ? GuildNote(
              title: 'The ledger is smudged',
              message:
                  'Your deeds and honours could not be read from the Guild Hall. Check your connection and try again.',
              action: GuildButton(label: 'Try again', onPressed: ledger.load),
            )
          : const GuildNote(title: 'Turning the pages', busy: true),
    );
  }
}

/// The hero's deeds, kept as accounts in the ledger.
class _Accounts extends StatelessWidget {
  const _Accounts({required this.deeds});

  final Deeds deeds;

  @override
  Widget build(BuildContext context) {
    return LedgerSheet(
      seed: 5,
      ruled: false,
      padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
      child: Column(
        children: [
          DeedLine(art: GuildAssets.questScroll, label: 'Quests fulfilled', value: '${deeds.questsFulfilled}'),
          DeedLine(art: GuildAssets.questBoot, label: 'Trials completed', value: '${deeds.trialsDone}'),
          DeedLine(art: GuildAssets.emblemIronBody, label: 'Journeys completed', value: '${deeds.journeysCompleted}'),
          DeedLine(art: GuildAssets.bossDragon, label: 'Bosses slain', value: '${deeds.bossesSlain}'),
          DeedLine(art: BazaarAssets.coin, label: 'Gold in your purse', value: '${deeds.coins}'),
        ],
      ),
    );
  }
}

class _Preferences extends StatelessWidget {
  const _Preferences({
    required this.settings,
    required this.name,
    required this.onEditCard,
    required this.onPickNudgeTime,
    this.onLogOut,
  });

  final SettingsController settings;
  final String name;
  final VoidCallback onEditCard;
  final ValueChanged<AppSettings> onPickNudgeTime;
  final VoidCallback? onLogOut;

  @override
  Widget build(BuildContext context) {
    final s = settings.settings;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: s.nudgeMinute ~/ 60, minute: s.nudgeMinute % 60),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PreferenceGroup(
          caption: 'Feel',
          seed: 71,
          children: [
            PreferenceSwitch(
              title: 'Haptics',
              subtitle: 'A buzz on taps, oaths and claimed bounties',
              value: s.haptics,
              onChanged: (v) => settings.update((s) => s.copyWith(haptics: v)),
            ),
            PreferenceSwitch(
              title: 'Calm motion',
              subtitle: 'No swaying notices or breaking seals',
              value: s.calmMotion,
              onChanged: (v) => settings.update((s) => s.copyWith(calmMotion: v)),
            ),
            PreferenceSwitch(
              title: 'Larger lettering',
              subtitle: 'Everything written a little bigger',
              value: s.largeLettering,
              onChanged: (v) => settings.update((s) => s.copyWith(largeLettering: v)),
            ),
          ],
        ),
        const SizedBox(height: GuildSpace.xl),
        PreferenceGroup(
          caption: 'Reminders',
          seed: 73,
          note: 'Saved for when the guild’s messengers can reach your phone.',
          children: [
            PreferenceSwitch(
              title: 'Daily nudge',
              subtitle: 'A word from your Buddy to look at the board',
              value: s.dailyNudge,
              onChanged: (v) => settings.update((s) => s.copyWith(dailyNudge: v)),
            ),
            if (s.dailyNudge) PreferenceLink(title: 'Nudge me at', value: time, onTap: () => onPickNudgeTime(s)),
            PreferenceSwitch(
              title: 'Deadline warnings',
              subtitle: 'The day before a quest is due',
              value: s.deadlineWarnings,
              onChanged: (v) => settings.update((s) => s.copyWith(deadlineWarnings: v)),
            ),
          ],
        ),
        const SizedBox(height: GuildSpace.xl),
        PreferenceGroup(
          caption: 'Account',
          seed: 79,
          children: [
            PreferenceInfo(title: 'Hero name', value: name),
            PreferenceLink(title: 'Your portrait', subtitle: 'Avatar, companion and what you wear', onTap: onEditCard),
            if (onLogOut != null) PreferenceLink(title: 'Log out', danger: true, onTap: onLogOut!),
          ],
        ),
      ],
    );
  }
}
