import 'package:dio/dio.dart';

import '../../core/api_exception.dart';
import '../theme/guild_assets.dart';
import 'models.dart';
import 'quest_repository.dart';

/// The Guild Hall as the server keeps it: GuildHallController under
/// /api/guild-hall. Every call answers with the whole hall (GuildHallDTO),
/// so the board is always redrawn from what the server says, never patched.
///
/// The JWT is added by the shared Dio (see createDio), so every request here
/// carries `Authorization: Bearer <token>`.
///
/// [fetchGuildHall] throws [ApiException]. The four actions throw
/// [QuestActionException], which the quest page shows as a toast.
class ApiQuestRepository implements QuestRepository {
  ApiQuestRepository(this._dio);

  final Dio _dio;

  static const _base = '/api/guild-hall';

  /// GET /api/guild-hall
  @override
  Future<GuildHallData> fetchGuildHall() async {
    try {
      return _parse((await _dio.get<dynamic>(_base)).data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// POST /api/guild-hall/quests/{questId}/oath
  @override
  Future<GuildHallData> swearOath(String questId) => _act(
        () => _dio.post<dynamic>('$_base/quests/$questId/oath'),
        conflict: 'This quest cannot be sworn right now.',
      );

  /// DELETE /api/guild-hall/quests/{questId}/oath
  @override
  Future<GuildHallData> abandonOath(String questId) => _act(
        () => _dio.delete<dynamic>('$_base/quests/$questId/oath'),
        conflict: 'Only sworn quests can be abandoned.',
      );

  /// PATCH /api/guild-hall/quests/{questId}/trials/{trialId}  {"done": bool}
  @override
  Future<GuildHallData> setTrialDone(
    String questId,
    String trialId, {
    required bool done,
  }) =>
      _act(
        () => _dio.patch<dynamic>(
          '$_base/quests/$questId/trials/$trialId',
          data: {'done': done},
        ),
        conflict: 'Swear the oath before attempting its trials.',
      );

  /// POST /api/guild-hall/quests/{questId}/claim
  @override
  Future<GuildHallData> claimBounty(String questId) => _act(
        () => _dio.post<dynamic>('$_base/quests/$questId/claim'),
        conflict: 'Finish every trial before claiming the bounty.',
      );

  /// Runs one action and turns any failure into a [QuestActionException].
  ///
  /// The server refuses a move the rules forbid with 409 and an unknown quest
  /// or trial with 404. Its own reason is used when the response carries one;
  /// by default Spring leaves it out, so [conflict] stands in for it.
  Future<GuildHallData> _act(
    Future<Response<dynamic>> Function() call, {
    required String conflict,
  }) async {
    try {
      return _parse((await call()).data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final reason = _serverReason(e.response?.data);
      if (status == 409) throw QuestActionException(reason ?? conflict);
      if (status == 404) {
        throw QuestActionException(reason ?? 'That quest is no longer on the board.');
      }
      throw QuestActionException(ApiException.fromDio(e).message);
    } on QuestActionException {
      rethrow;
    } catch (_) {
      throw QuestActionException('Unexpected answer from the server.');
    }
  }

  /// The reason in a Spring error body, if it sent one: `message` in the
  /// classic body, `detail` in a ProblemDetail.
  static String? _serverReason(Object? body) {
    if (body is! Map) return null;
    for (final key in const ['message', 'detail']) {
      final value = body[key];
      if (value is String && value.trim().isNotEmpty && value != 'No message available') {
        return value;
      }
    }
    return null;
  }

  static GuildHallData _parse(Object? body) {
    try {
      return GuildHallJson.hall(body! as Map<String, dynamic>);
    } catch (_) {
      throw const ApiException('Unexpected answer from the server.');
    }
  }
}

/// Reads the server's GuildHallDTO into the app's models.
///
/// Throws if a required field is missing or has the wrong type; optional ones
/// (texts, deadline, rewards) fall back to something sensible.
abstract final class GuildHallJson {
  /// GuildHallDTO: hero, journeys, newToday
  static GuildHallData hall(Map<String, dynamic> json) => GuildHallData(
        hero: hero(json['hero'] as Map<String, dynamic>),
        journeys: [
          for (final j in (json['journeys'] as List? ?? const []))
            journey(j as Map<String, dynamic>),
        ],
        newToday: (json['newToday'] as num?)?.toInt() ?? 0,
      );

  /// HeroProgressDTO: rankTitle, level, xp, xpToNext, coins
  static HeroProgress hero(Map<String, dynamic> json) => HeroProgress(
        rankTitle: json['rankTitle'] as String? ?? '',
        level: (json['level'] as num).toInt(),
        xp: (json['xp'] as num).toInt(),
        xpToNext: (json['xpToNext'] as num).toInt(),
        coins: (json['coins'] as num?)?.toInt() ?? 0,
      );

  /// GuildHallJourneyDTO: id, name, emblem, quote, bountyXp, bountyTitle, quests
  static Journey journey(Map<String, dynamic> json) => Journey(
        id: _id(json['id']),
        name: json['name'] as String? ?? '',
        emblemAsset: GuildAssets.journeyEmblem(json['emblem'] as String?),
        quote: json['quote'] as String? ?? '',
        bountyXp: (json['bountyXp'] as num?)?.toInt() ?? 0,
        bountyTitle: json['bountyTitle'] as String?,
        quests: [
          for (final q in (json['quests'] as List? ?? const []))
            quest(q as Map<String, dynamic>),
        ],
      );

  /// GuildHallQuestDTO: id, journeyId, title, flavor, description, icon, xp,
  /// peril (1-3), status (open|sworn|sealed|fulfilled), trials, deadline
  /// (ISO instant), isBoss, titleReward, sealedReason, prerequisiteId
  static Quest quest(Map<String, dynamic> json) {
    final id = _id(json['id']);
    final isBoss = json['isBoss'] as bool? ?? false;
    final prerequisite = json['prerequisiteId'];
    return Quest(
      id: id,
      journeyId: _id(json['journeyId']),
      title: json['title'] as String? ?? '',
      flavor: json['flavor'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconAsset: GuildAssets.questIcon(json['icon'] as String?, isBoss: isBoss),
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      peril: _peril(json['peril']),
      status: _status(json['status']),
      trials: [
        for (final t in (json['trials'] as List? ?? const []))
          trial(t as Map<String, dynamic>),
      ],
      deadline: _instant(json['deadline']),
      isBoss: isBoss,
      titleReward: json['titleReward'] as String?,
      sealedReason: json['sealedReason'] as String?,
      prerequisiteId: prerequisite == null ? null : _id(prerequisite),
      paper: _paperFor(id),
    );
  }

  /// GuildHallTrialDTO: id, title, done
  static Trial trial(Map<String, dynamic> json) => Trial(
        id: _id(json['id']),
        title: json['title'] as String? ?? '',
        done: json['done'] as bool? ?? false,
      );

  /// The server's ids are numbers; the app keeps them as strings.
  static String _id(Object? value) => switch (value) {
        final num n => n.toInt().toString(),
        final String s when s.isNotEmpty => s,
        _ => throw FormatException('Bad id: $value'),
      };

  static Peril _peril(Object? value) {
    final skulls = (value as num?)?.toInt() ?? 1;
    return Peril.values.firstWhere(
      (p) => p.skulls == skulls,
      orElse: () => skulls > 3 ? Peril.legendary : Peril.minor,
    );
  }

  static QuestStatus _status(Object? value) {
    final name = (value as String? ?? '').toLowerCase();
    return QuestStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => QuestStatus.open,
    );
  }

  /// An ISO-8601 instant ("2026-12-12T18:00:00Z"), or epoch seconds if the
  /// server is set to write dates as numbers. Shown in local time.
  static DateTime? _instant(Object? value) => switch (value) {
        final String s => DateTime.tryParse(s)?.toLocal(),
        final num n => DateTime.fromMillisecondsSinceEpoch((n * 1000).round(), isUtc: true).toLocal(),
        _ => null,
      };

  /// The server has no paper colour; vary it by id, as the mock board does,
  /// so neighbouring notices do not all look alike. Stable across reloads.
  static PaperTone _paperFor(String id) {
    final n = int.tryParse(id) ?? id.hashCode;
    return PaperTone.values[n.abs() % PaperTone.values.length];
  }
}
