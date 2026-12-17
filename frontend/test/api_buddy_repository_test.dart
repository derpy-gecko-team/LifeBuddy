import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifebuddy/buddy/data/api_buddy_repository.dart';
import 'package:lifebuddy/buddy/data/buddy_repository.dart';
import 'package:lifebuddy/core/api_client.dart';

import 'api_quest_repository_test.dart' show FakeServer;

void main() {
  late FakeServer server;

  ApiBuddyRepository withServer(({int status, Object? body}) Function(RequestOptions, Object?) respond) {
    server = FakeServer(respond);
    final dio = createDio(readToken: () async => 'jwt-123')..httpClientAdapter = server;
    return ApiBuddyRepository(dio);
  }

  test('posts the trimmed text to /api/guide/interact with the bearer token', () async {
    final repository = withServer((_, _) => (status: 200, body: {'guideMessage': 'Hello, hero.'}));

    await repository.interact('  I want to run a 5k  ');

    final request = server.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/guide/interact');
    expect(request.headers['Authorization'], 'Bearer jwt-123');
    expect(request.receiveTimeout, ApiBuddyRepository.replyTimeout);
    expect(server.bodies.single, {'userText': 'I want to run a 5k'});
  });

  test('reads the message, the quests it touched and the new map tile', () async {
    final repository = withServer(
      (_, _) => (
        status: 200,
        body: {
          'guideMessage': 'A new journey begins.',
          'updatedQuests': [
            {'id': 12, 'title': 'Run a 5k', 'status': 'OPEN'},
            {'id': 7, 'title': 'Stretch', 'status': 'FULFILLED'},
          ],
          'newMapTile': {'tileId': 4, 'tileType': 'FOREST', 'q': 1, 'r': -2, 'rotation': 3},
        },
      ),
    );

    final reply = await repository.interact('I want to run a 5k, and I stretched');

    expect(reply.message, 'A new journey begins.');
    expect(reply.updatedQuests.map((q) => q.id), ['12', '7']);
    expect(reply.updatedQuests.map((q) => q.fulfilled), [false, true]);
    expect(reply.newMapTile?.tileId, '4');
    expect(reply.newMapTile?.tileType, 'FOREST');
    expect((reply.newMapTile?.q, reply.newMapTile?.r, reply.newMapTile?.rotation), (1, -2, 3));
  });

  test('a message-only answer has no quests and no tile', () async {
    final repository = withServer(
      (_, _) => (status: 200, body: {'guideMessage': 'Hm.', 'updatedQuests': <Object>[], 'newMapTile': null}),
    );

    final reply = await repository.interact('hello');

    expect(reply.updatedQuests, isEmpty);
    expect(reply.newMapTile, isNull);
  });

  test('a server error becomes a BuddyException with a readable message', () async {
    final repository = withServer((_, _) => (status: 500, body: {'message': 'boom'}));

    await expectLater(
      repository.interact('hello'),
      throwsA(isA<BuddyException>().having((e) => e.message, 'message', contains('server had a problem'))),
    );
  });

  test('an unexpected body becomes a BuddyException', () async {
    final repository = withServer((_, _) => (status: 200, body: {'nope': true}));

    await expectLater(repository.interact('hello'), throwsA(isA<BuddyException>()));
  });

  test('blank or too long text is refused without calling the server', () async {
    final repository = withServer((_, _) => (status: 200, body: {'guideMessage': 'unused'}));

    await expectLater(repository.interact('   '), throwsA(isA<BuddyException>()));
    await expectLater(
      repository.interact('a' * (BuddyRepository.maxMessageLength + 1)),
      throwsA(isA<BuddyException>()),
    );
    expect(server.requests, isEmpty);
  });
}
