import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifebuddy/auth/auth_api.dart';
import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:lifebuddy/auth/auth_scope.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/auth/session_store.dart';
import 'package:lifebuddy/bazaar/data/mock_bazaar_repository.dart';
import 'package:lifebuddy/bazaar/data/models.dart';
import 'package:lifebuddy/bazaar/state/bazaar_controller.dart';
import 'package:lifebuddy/core/haptics.dart';
import 'package:lifebuddy/guildhall/data/mock_quest_repository.dart';
import 'package:lifebuddy/ledger/data/guild_card.dart';
import 'package:lifebuddy/ledger/data/honours.dart';
import 'package:lifebuddy/ledger/pages/honours_page.dart';
import 'package:lifebuddy/ledger/theme/ledger_theme.dart';
import 'package:lifebuddy/pages/ledger_page.dart';
import 'package:lifebuddy/settings/app_settings.dart';
import 'package:lifebuddy/settings/settings_controller.dart';
import 'package:lifebuddy/settings/settings_store.dart';
import 'package:lifebuddy/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class _MemorySessions implements SessionStore {
  AuthSession? saved;

  @override
  Future<AuthSession?> read() async => saved;

  @override
  Future<void> write(AuthSession session) async => saved = session;

  @override
  Future<void> clear() async => saved = null;
}

final _counting = HonourKind(
  id: 'test',
  name: 'Test',
  art: '',
  goals: const [1, 10, 25],
  count: (d) => d.questsFulfilled,
  task: (n) => 'Do $n',
);

void main() {
  group('honours', () {
    test('a tier is earned when its goal is reached, and progress counts from the last tier', () {
      expect(Honour(_counting, 0).tier, 0);
      expect(Honour(_counting, 0).earned, isFalse);
      expect(Honour(_counting, 0).nextGoal, 1);

      final partWay = Honour(_counting, 4);
      expect(partWay.tier, 1);
      expect(partWay.nextGoal, 10);
      expect(partWay.progress, closeTo(3 / 9, 1e-9));
      expect(partWay.task, 'Do 10');

      final done = Honour(_counting, 30);
      expect(done.tier, 3);
      expect(done.complete, isTrue);
      expect(done.nextGoal, isNull);
      expect(done.progress, 1);
      expect(done.task, 'Do 25');
    });

    test('the metal follows the tier', () {
      expect(Metal.forTier(0, 3), Metal.none);
      expect(Metal.forTier(1, 3), Metal.copper);
      expect(Metal.forTier(2, 3), Metal.silver);
      expect(Metal.forTier(3, 3), Metal.gold);
      expect(Metal.forTier(1, 2), Metal.copper);
      expect(Metal.forTier(2, 2), Metal.gold);
    });

    test('deeds are counted from the Guild Hall and the Bazaar', () async {
      final hall = await MockQuestRepository().fetchGuildHall();
      final bazaar = BazaarController(MockBazaarRepository(latency: Duration.zero));
      await bazaar.load();

      final deeds = Deeds.count(hall, bazaar: bazaar.data);
      final fulfilled = hall.allQuests.where((q) => q.status.name == 'fulfilled').length;
      expect(deeds.questsFulfilled, fulfilled);
      expect(deeds.level, hall.hero.level);
      expect(deeds.coins, hall.hero.coins);
      expect(deeds.waresOwned, bazaar.data!.chest.length);
      expect(deeds.trialsDone, hall.allQuests.fold<int>(0, (sum, q) => sum + q.trialsDone));

      final honours = honoursFor(deeds);
      expect(honours.map((h) => h.id).toSet(), hasLength(honourKinds.length));
      expect(honours.firstWhere((h) => h.id == 'oathkeeper').count, fulfilled);
    });

    test('the honours shown first are the closest to their next tier, complete ones last', () {
      final honours = [
        Honour(_counting, 30), // complete
        Honour(_counting, 2), // 1/9 of the way to tier II
        Honour(_counting, 8), // 7/9 of the way
        Honour(_counting, 0), // not started
      ];
      final shown = nextHonours(honours, count: 4);
      expect(shown.map((h) => h.count), [8, 2, 0, 30]);
      expect(nextHonours(honours), hasLength(3));
    });
  });

  group('guild card', () {
    test('wears the portrait, title and frame worn in the Bazaar', () async {
      final bazaar = BazaarController(MockBazaarRepository(latency: Duration.zero));
      await bazaar.load();
      expect(GuildCard.of('Ana', bazaar.data).portrait, isNull);

      await bazaar.buy('avatar-forager');
      await bazaar.setWorn('avatar-forager', true);
      await bazaar.buy('title-ironclad');
      await bazaar.setWorn('title-ironclad', true);

      final card = GuildCard.of('Ana', bazaar.data);
      expect(card.portrait?.id, 'avatar-forager');
      expect(card.titleText, 'Ironclad');
      expect(card.framed, isFalse);
      expect(GuildCard.owned(bazaar.data, CardSlot.portrait).map((w) => w.id), ['avatar-forager']);
    });

    test('hangs the hat, cloak and companion worn in the Bazaar around the portrait', () async {
      final bazaar = BazaarController(MockBazaarRepository(latency: Duration.zero));
      await bazaar.load();
      await bazaar.setWorn('ironclad-helm', true);
      await bazaar.buy('crimson-cloak', dye: WareDye.moss);
      await bazaar.setWorn('crimson-cloak', true);
      await bazaar.buy('dragon-egg');
      await bazaar.setWorn('dragon-egg', true);

      final card = GuildCard.of('Ana', bazaar.data);
      expect(card.head?.id, 'ironclad-helm');
      expect(card.companion?.id, 'dragon-egg');
      expect(GuildCard.art(card.cape!), endsWith('crimson_cloak_moss.png'));
      expect(card.describe(), 'Portrait of Ana with Dragon Egg, Ironclad Helm and Crimson Cloak hung beside it');
    });
  });

  test('the wardrobe starts the hero dressed, one ware per slot', () async {
    final data = await MockBazaarRepository.wardrobe().fetchBazaar();
    final card = GuildCard.of('Ana', data);
    expect(card.portrait?.id, 'avatar-rogue');
    expect(card.companion?.id, 'moon-owl');
    expect(card.head?.id, 'wizards-hat');
    expect(card.cape?.id, 'crimson-cloak');
    expect(card.framed, isTrue);
    expect(card.titleText, 'Ironclad');
    expect(GuildCard.owned(data, CardSlot.head).map((w) => w.id), containsAll(['wizards-hat', 'ironclad-helm']));
    expect(data.wares.where((w) => w.worn && w.slot == CardSlot.head), hasLength(1));
  });

  group('settings', () {
    tearDown(() => Haptics.enabled = true);

    test('survive a round trip, and old or broken values fall back to the defaults', () {
      const custom = AppSettings(haptics: false, calmMotion: true, dailyNudge: true, nudgeMinute: 20 * 60 + 30);
      expect(AppSettings.fromJson(custom.toJson()), custom);
      expect(
        AppSettings.fromJson({'haptics': 'yes', 'nudgeMinute': 99999, 'calmMotion': true}),
        const AppSettings(calmMotion: true),
      );
    });

    test('a change is applied at once and saved', () async {
      final store = MemorySettingsStore();
      final controller = SettingsController(store);

      await controller.update((s) => s.copyWith(haptics: false));
      expect(controller.settings.haptics, isFalse);
      expect(Haptics.enabled, isFalse);
      expect(store.saved?.haptics, isFalse);
    });

    test('saved settings are loaded at start-up', () async {
      final controller = SettingsController(MemorySettingsStore(const AppSettings(largeLettering: true, haptics: false)));
      await controller.load();
      expect(controller.settings.largeLettering, isTrue);
      expect(Haptics.enabled, isFalse);
    });
  });

  group('cabin tab', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    late AuthRepository auth;
    late SettingsController settings;
    late MemorySettingsStore store;

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final sessions = _MemorySessions()..saved = const AuthSession(token: 't', userId: 1, username: 'Bogdana');
      auth = AuthRepository(api: AuthApi(Dio()), store: sessions);
      await auth.restoreSession();
      store = MemorySettingsStore();
      settings = SettingsController(store);
      final bazaar = BazaarController(MockBazaarRepository(latency: Duration.zero));
      await tester.runAsync(bazaar.load);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: AuthScope(
          auth: auth,
          child: LedgerPage(quests: MockQuestRepository(), bazaar: bazaar, settings: settings),
        ),
      ));
      // The mock board answers after a moment; the fonts load for real.
      for (var i = 0; i < 20 && find.text('Quests fulfilled').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> showPreferences(WidgetTester tester) async {
      await tester.scrollUntilVisible(find.text('Log out'), 300, scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('shows the hero, their deeds and their honours', (tester) async {
      await open(tester);

      expect(find.text('Bogdana'), findsWidgets);
      expect(find.text('Quests fulfilled'), findsOneWidget);
      expect(find.text('Honours'), findsOneWidget);
      expect(find.textContaining('See all ${honourKinds.length} honours'), findsOneWidget);
    });

    testWidgets('flipping a preference saves it', (tester) async {
      await open(tester);
      await showPreferences(tester);

      await tester.tap(find.text('Calm motion'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(settings.settings.calmMotion, isTrue);
      expect(store.saved?.calmMotion, isTrue);

      // The nudge's time is only asked for once the nudge is on.
      expect(find.text('Nudge me at'), findsNothing);
      await tester.tap(find.text('Daily nudge'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Nudge me at'), findsOneWidget);
    });

    testWidgets('logging out asks first', (tester) async {
      await open(tester);
      await showPreferences(tester);

      await tester.tap(find.text('Log out'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Leave the cabin?'), findsOneWidget);

      await tester.tap(find.text('Stay'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(auth.session.value, isNotNull);

      await tester.tap(find.text('Log out'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Log out').last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(auth.session.value, isNull);
    });

    testWidgets('the honours page lists every honour', (tester) async {
      await open(tester);

      await tester.ensureVisible(find.text('See all'));
      await tester.pump();
      await tester.tap(find.text('See all'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      // The rails further down are built as they are scrolled to.
      final wall = find.descendant(of: find.byType(HonoursPage), matching: find.byType(Scrollable));
      for (final kind in honourKinds) {
        await tester.scrollUntilVisible(find.text(kind.name), 120, scrollable: wall);
        expect(find.text(kind.name), findsOneWidget);
      }
    });
  });
}
