import '../../bazaar/data/models.dart';
import '../../bazaar/theme/bazaar_assets.dart';
import '../../guildhall/data/models.dart';
import '../../guildhall/theme/guild_assets.dart';

/// What the hero has done, counted from the Guild Hall and the Bazaar.
///
/// Worked out on the phone for now. Once the backend keeps honours (and the
/// dates they were earned), it should send these numbers instead.
class Deeds {
  const Deeds({
    required this.questsFulfilled,
    required this.questsBegun,
    required this.trialsDone,
    required this.journeysCompleted,
    required this.bossesSlain,
    required this.legendaryFulfilled,
    required this.titlesEarned,
    required this.level,
    required this.coins,
    required this.waresOwned,
  });

  factory Deeds.count(GuildHallData hall, {BazaarData? bazaar}) {
    final quests = hall.allQuests;
    final fulfilled = quests.where((q) => q.status == QuestStatus.fulfilled).toList();
    return Deeds(
      questsFulfilled: fulfilled.length,
      questsBegun: quests.where((q) => q.status == QuestStatus.sworn || q.status == QuestStatus.fulfilled).length,
      trialsDone: quests.fold(0, (sum, q) => sum + q.trialsDone),
      journeysCompleted: hall.journeys.where((j) => j.isComplete).length,
      bossesSlain: fulfilled.where((q) => q.isBoss).length,
      legendaryFulfilled: fulfilled.where((q) => q.peril == Peril.legendary).length,
      titlesEarned:
          fulfilled.where((q) => q.titleReward != null).length +
          hall.journeys.where((j) => j.isComplete && j.bountyTitle != null).length,
      level: hall.hero.level,
      coins: hall.hero.coins,
      waresOwned: bazaar?.chest.length ?? 0,
    );
  }

  final int questsFulfilled;
  final int questsBegun;
  final int trialsDone;
  final int journeysCompleted;
  final int bossesSlain;
  final int legendaryFulfilled;
  final int titlesEarned;
  final int level;
  final int coins;
  final int waresOwned;
}

/// One kind of honour, and what it takes to earn each of its tiers.
class HonourKind {
  const HonourKind({
    required this.id,
    required this.name,
    required this.art,
    required this.goals,
    required this.count,
    required this.task,
  });

  final String id;
  final String name;
  final String art;

  /// How many of the thing each tier needs, smallest first.
  final List<int> goals;

  final int Function(Deeds deeds) count;

  /// What to do to reach [goal], e.g. "Fulfil 10 quests".
  final String Function(int goal) task;

  Honour of(Deeds deeds) => Honour(this, count(deeds));
}

/// A [HonourKind] with the hero's progress in it.
class Honour {
  const Honour(this.kind, this.count);

  final HonourKind kind;
  final int count;

  String get id => kind.id;
  String get name => kind.name;
  String get art => kind.art;
  int get tiers => kind.goals.length;

  /// How many tiers are earned: 0 means not earned at all.
  int get tier => kind.goals.where((goal) => count >= goal).length;

  bool get earned => tier > 0;
  bool get complete => tier == tiers;

  /// The goal of the next tier, or null once every tier is earned.
  int? get nextGoal => complete ? null : kind.goals[tier];

  /// How far along the next tier is, from 0 to 1 (1 once complete).
  double get progress {
    final goal = nextGoal;
    if (goal == null) return 1;
    final from = tier == 0 ? 0 : kind.goals[tier - 1];
    return ((count - from) / (goal - from)).clamp(0.0, 1.0);
  }

  /// What to do next, or what was done, for the last tier.
  String get task => kind.task(nextGoal ?? kind.goals.last);
}

String _plural(int n, String one, [String? many]) => n == 1 ? one : (many ?? '${one}s');

/// Every honour, in the order the Ledger shows them.
final honourKinds = <HonourKind>[
  HonourKind(
    id: 'oathkeeper',
    name: 'Oathkeeper',
    art: GuildAssets.questScroll,
    goals: const [1, 10, 25],
    count: (d) => d.questsFulfilled,
    task: (n) => 'Fulfil $n ${_plural(n, 'quest')}',
  ),
  HonourKind(
    id: 'trailblazer',
    name: 'Trailblazer',
    art: GuildAssets.questBoot,
    goals: const [5, 25, 100],
    count: (d) => d.trialsDone,
    task: (n) => 'Complete $n ${_plural(n, 'trial')}',
  ),
  HonourKind(
    id: 'bold-heart',
    name: 'Bold Heart',
    art: GuildAssets.badgeFlame,
    goals: const [1, 5, 15],
    count: (d) => d.questsBegun,
    task: (n) => 'Swear the oath of $n ${_plural(n, 'quest')}',
  ),
  HonourKind(
    id: 'pathfinder',
    name: 'Pathfinder',
    art: GuildAssets.crestSword,
    goals: const [1, 3, 5],
    count: (d) => d.journeysCompleted,
    task: (n) => 'Complete $n ${_plural(n, 'journey')}',
  ),
  HonourKind(
    id: 'dragonslayer',
    name: 'Dragonslayer',
    art: GuildAssets.bossDragon,
    goals: const [1, 3, 10],
    count: (d) => d.bossesSlain,
    task: (n) => 'Fulfil $n boss ${_plural(n, 'quest')}',
  ),
  HonourKind(
    id: 'daredevil',
    name: 'Daredevil',
    art: GuildAssets.badgeSkull,
    goals: const [1, 5, 10],
    count: (d) => d.legendaryFulfilled,
    task: (n) => 'Fulfil $n legendary ${_plural(n, 'quest')}',
  ),
  HonourKind(
    id: 'seasoned',
    name: 'Seasoned',
    art: GuildAssets.rankShield,
    goals: const [3, 5, 10],
    count: (d) => d.level,
    task: (n) => 'Reach level $n',
  ),
  HonourKind(
    id: 'treasure-keeper',
    name: 'Treasure Keeper',
    art: GuildAssets.coinPouch,
    goals: const [100, 500, 1000],
    count: (d) => d.coins,
    task: (n) => 'Hold $n gold at once',
  ),
  HonourKind(
    id: 'collector',
    name: 'Collector',
    art: BazaarAssets.chestPouch,
    goals: const [3, 8, 15],
    count: (d) => d.waresOwned,
    task: (n) => 'Keep $n ${_plural(n, 'ware')} in your chest',
  ),
  HonourKind(
    id: 'renowned',
    name: 'Renowned',
    art: GuildAssets.iconCrown,
    goals: const [1, 3],
    count: (d) => d.titlesEarned,
    task: (n) => 'Earn $n ${_plural(n, 'title')} from quests or journeys',
  ),
];

List<Honour> honoursFor(Deeds deeds) => [for (final kind in honourKinds) kind.of(deeds)];

/// The honours worth showing first: the ones closest to their next tier,
/// then the ones already complete.
List<Honour> nextHonours(List<Honour> honours, {int count = 3}) {
  final open = honours.where((h) => !h.complete).toList()
    ..sort((a, b) {
      final byProgress = b.progress.compareTo(a.progress);
      return byProgress != 0 ? byProgress : b.tier.compareTo(a.tier);
    });
  return [...open, ...honours.where((h) => h.complete)].take(count).toList();
}
