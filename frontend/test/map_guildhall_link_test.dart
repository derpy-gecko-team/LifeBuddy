import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lifebuddy/guildhall/data/mock_quest_repository.dart';
import 'package:lifebuddy/guildhall/pages/journey_page.dart';
import 'package:lifebuddy/guildhall/state/guild_hall_remote.dart';
import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/widgets/tile_sheet.dart';
import 'package:lifebuddy/pages/guild_hall_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  HexTile tile({JourneyStatus status = JourneyStatus.active}) => HexTile(
        id: 7,
        title: 'The Iron Body',
        tileType: 'GENERAL',
        q: 0,
        r: 0,
        status: status,
        totalQuests: 4,
        completedQuests: status == JourneyStatus.completed ? 4 : 1,
      );

  Future<void> showSheet(WidgetTester tester, HexTile tile, ValueChanged<HexTile> onOpen) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showTileSheet(context, tile, onOpenJourney: onOpen),
          child: const Text('tap'),
        ),
      ),
    ));
    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
  }

  group('map tile sheet', () {
    testWidgets('an active tile opens its journey', (tester) async {
      HexTile? opened;
      await showSheet(tester, tile(), (t) => opened = t);
      await tester.tap(find.text('Open journey'));
      await tester.pumpAndSettle();
      expect(opened?.id, 7);
      expect(find.text('Open journey'), findsNothing, reason: 'the sheet closes');
    });

    testWidgets('a completed tile can still be viewed', (tester) async {
      HexTile? opened;
      await showSheet(tester, tile(status: JourneyStatus.completed), (t) => opened = t);
      expect(find.text('Journey completed'), findsOneWidget);
      await tester.tap(find.text('View journey'));
      await tester.pumpAndSettle();
      expect(opened?.id, 7);
    });
  });

  group('guild hall remote', () {
    Future<GuildHallRemote> hall(WidgetTester tester) async {
      final remote = GuildHallRemote();
      addTearDown(remote.dispose);
      await tester.pumpWidget(MaterialApp(home: GuildHallPage(repository: MockQuestRepository(), remote: remote)));
      await tester.pump(const Duration(milliseconds: 400));
      return remote;
    }

    testWidgets('opening a journey shows its page', (tester) async {
      final remote = await hall(tester);
      expect(find.byType(JourneyPage), findsNothing);

      remote.openJourney('iron-body');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(JourneyPage), findsOneWidget);

      // Asked again from the map, it replaces the page rather than stacking.
      remote.openJourney('scholar-tower');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(JourneyPage), findsOneWidget);
    });

    testWidgets('a journey the hall does not know leaves the board', (tester) async {
      final remote = await hall(tester);
      remote.openJourney('no-such-journey');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(JourneyPage), findsNothing);
    });
  });
}
