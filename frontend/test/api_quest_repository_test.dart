import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifebuddy/core/api_client.dart';
import 'package:lifebuddy/core/api_exception.dart';
import 'package:lifebuddy/guildhall/data/api_quest_repository.dart';
import 'package:lifebuddy/guildhall/data/models.dart';
import 'package:lifebuddy/guildhall/data/quest_repository.dart';
import 'package:lifebuddy/guildhall/theme/guild_assets.dart';

/// A GuildHallDTO as GuildHallService writes it.
Map<String, dynamic> hallJson({String status = 'sworn', bool trialDone = false}) => {
      'hero': {'rankTitle': 'Novice', 'level': 2, 'xp': 40, 'xpToNext': 200, 'coins': 15},
      'newToday': 1,
      'journeys': [
        {
          'id': 3,
          'name': 'The Iron Body',
          'emblem': 'iron_body',
          'quote': 'Steel is forged one blow at a time.',
          'bountyXp': 250,
          'bountyTitle': null,
          'quests': [
            {
              'id': 12,
              'journeyId': 3,
              'title': 'Walk the Ten Thousand Steps',
              'flavor': 'March the city walls.',
              'description': 'Walk until the counter reads ten thousand.',
              'icon': 'boot',
              'xp': 60,
              'peril': 2,
              'status': status,
              'trials': [
                {'id': 101, 'title': 'Morning march', 'done': trialDone},
              ],
              'deadline': '2026-12-12T18:00:00Z',
              'isBoss': false,
              'titleReward': null,
              'sealedReason': null,
              'prerequisiteId': null,
            },
            {
              'id': 13,
              'journeyId': 3,
              'title': 'The Exam Wyrm',
              'flavor': null,
              'description': null,
              'icon': null,
              'xp': 500,
              'peril': 3,
              'status': 'sealed',
              'trials': <Object>[],
              'deadline': null,
              'isBoss': true,
              'titleReward': null,
              'sealedReason': 'Finish "Walk the Ten Thousand Steps" first',
              'prerequisiteId': 12,
            },
          ],
        },
      ],
    };

/// Answers every request with [respond] and remembers what was asked.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.respond);

  final ({int status, Object? body}) Function(RequestOptions request, Object? body) respond;
  final requests = <RequestOptions>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    Object? sent;
    if (requestStream != null) {
      final bytes = await requestStream.expand((chunk) => chunk).toList();
      if (bytes.isNotEmpty) sent = jsonDecode(utf8.decode(bytes));
    }
    requests.add(options);
    bodies.add(sent);
    final answer = respond(options, sent);
    return ResponseBody.fromString(
      answer.body == null ? '' : jsonEncode(answer.body),
      answer.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FakeServer server;
  late ApiQuestRepository repository;

  ApiQuestRepository withServer(({int status, Object? body}) Function(RequestOptions, Object?) respond) {
    server = FakeServer(respond);
    final dio = createDio(readToken: () async => 'jwt-123')..httpClientAdapter = server;
    return ApiQuestRepository(dio);
  }

  group('fetchGuildHall', () {
    setUp(() => repository = withServer((_, _) => (status: 200, body: hallJson())));

    test('calls GET /api/guild-hall with the bearer token', () async {
      await repository.fetchGuildHall();

      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/api/guild-hall');
      expect(request.headers['Authorization'], 'Bearer jwt-123');
    });

    test('reads the hall into the app models', () async {
      final hall = await repository.fetchGuildHall();

      expect(hall.newToday, 1);
      expect(hall.hero.rankTitle, 'Novice');
      expect(hall.hero.level, 2);
      expect(hall.hero.xpToNext, 200);

      final journey = hall.journeys.single;
      expect(journey.id, '3');
      expect(journey.emblemAsset, GuildAssets.emblemIronBody);
      expect(journey.bountyTitle, isNull);

      final walk = journey.quests.first;
      expect(walk.id, '12');
      expect(walk.journeyId, '3');
      expect(walk.iconAsset, GuildAssets.questBoot);
      expect(walk.peril, Peril.dire);
      expect(walk.status, QuestStatus.sworn);
      expect(walk.trials.single.id, '101');
      expect(walk.deadline, DateTime.utc(2026, 12, 12, 18).toLocal());

      final wyrm = journey.quests.last;
      expect(wyrm.status, QuestStatus.sealed);
      expect(wyrm.isBoss, isTrue);
      expect(wyrm.iconAsset, GuildAssets.bossDragon, reason: 'a boss with no icon gets the dragon');
      expect(wyrm.flavor, '');
      expect(wyrm.deadline, isNull);
      expect(wyrm.prerequisiteId, '12');
      expect(wyrm.sealedReason, contains('Walk the Ten Thousand Steps'));
    });

    test('an empty hall (a new hero) has no journeys', () async {
      repository = withServer((_, _) => (
            status: 200,
            body: {
              'hero': {'rankTitle': 'Novice', 'level': 1, 'xp': 0, 'xpToNext': 100, 'coins': 0},
              'journeys': <Object>[],
              'newToday': 0,
            },
          ));

      final hall = await repository.fetchGuildHall();
      expect(hall.journeys, isEmpty);
    });

    test('a failure becomes an ApiException', () async {
      repository = withServer((_, _) => (status: 500, body: null));
      await expectLater(repository.fetchGuildHall(), throwsA(isA<ApiException>()));
    });
  });

  group('actions', () {
    test('each one calls its endpoint and returns the new hall', () async {
      repository = withServer((_, _) => (status: 200, body: hallJson(trialDone: true)));

      await repository.swearOath('12');
      await repository.abandonOath('12');
      final afterTrial = await repository.setTrialDone('12', '101', done: true);
      await repository.claimBounty('12');

      expect([for (final r in server.requests) '${r.method} ${r.path}'], [
        'POST /api/guild-hall/quests/12/oath',
        'DELETE /api/guild-hall/quests/12/oath',
        'PATCH /api/guild-hall/quests/12/trials/101',
        'POST /api/guild-hall/quests/12/claim',
      ]);
      expect(server.bodies[2], {'done': true});
      expect(server.requests.every((r) => r.headers['Authorization'] == 'Bearer jwt-123'), isTrue);
      expect(afterTrial.allQuests.first.trials.single.done, isTrue);
    });

    test('a 409 is a QuestActionException, using the server reason when sent', () async {
      repository = withServer((_, _) => (
            status: 409,
            body: {'status': 409, 'error': 'Conflict', 'message': 'Finish "Walk" first.'},
          ));

      await expectLater(
        repository.swearOath('13'),
        throwsA(isA<QuestActionException>().having((e) => e.message, 'message', 'Finish "Walk" first.')),
      );
    });

    test('a 409 without a reason gets the action\'s own wording', () async {
      repository = withServer((_, _) => (status: 409, body: {'status': 409, 'error': 'Conflict'}));

      await expectLater(
        repository.claimBounty('12'),
        throwsA(isA<QuestActionException>()
            .having((e) => e.message, 'message', 'Finish every trial before claiming the bounty.')),
      );
    });

    test('a 404 and an unreachable server are QuestActionExceptions too', () async {
      repository = withServer((_, _) => (status: 404, body: null));
      await expectLater(repository.abandonOath('99'), throwsA(isA<QuestActionException>()));

      repository = withServer((_, _) => throw DioException.connectionError(
            requestOptions: RequestOptions(),
            reason: 'offline',
          ));
      await expectLater(
        repository.swearOath('12'),
        throwsA(isA<QuestActionException>().having((e) => e.message, 'message', contains("Can't reach the server"))),
      );
    });
  });

  group('GuildAssets names from the server', () {
    test('accept short names, file names and full paths', () {
      expect(GuildAssets.questIcon('sword'), GuildAssets.questSword);
      expect(GuildAssets.questIcon('quest_potion.png'), GuildAssets.questPotion);
      expect(GuildAssets.questIcon(GuildAssets.questScroll), GuildAssets.questScroll);
      expect(GuildAssets.journeyEmblem('scholar-tower'), GuildAssets.emblemScholarTower);
    });

    test('fall back instead of breaking', () {
      expect(GuildAssets.questIcon('unicorn'), GuildAssets.questScroll);
      expect(GuildAssets.questIcon(null, isBoss: true), GuildAssets.bossDragon);
      expect(GuildAssets.journeyEmblem(''), GuildAssets.rankShield);
    });
  });
}
