import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_assets.dart';
import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/guild_feedback.dart';
import '../../guildhall/widgets/guild_scaffold.dart';
import '../../guildhall/widgets/ornaments.dart';
import '../../guildhall/widgets/torn_paper.dart';
import '../data/honours.dart';
import '../theme/ledger_theme.dart';
import '../widgets/cabin.dart';
import '../widgets/honour_rail.dart';
import '../widgets/medallion.dart';

/// Every honour, earned or not, hung on rails along the cabin wall, three
/// to a rail.
class HonoursPage extends StatelessWidget {
  const HonoursPage({super.key, required this.honours});

  /// Rebuilt by the Ledger as the hero's deeds change.
  final ValueListenable<List<Honour>?> honours;

  @override
  Widget build(BuildContext context) {
    return CabinScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GuildTopBar(
            back: GuildBackLink(label: 'Cabin', onTap: () => Navigator.of(context).maybePop()),
          ),
          Expanded(
            child: ValueListenableBuilder<List<Honour>?>(
              valueListenable: honours,
              builder: (context, honours, _) {
                if (honours == null) {
                  return const Center(child: GuildNote(title: 'Polishing the medals', busy: true));
                }
                final earned = honours.where((h) => h.earned).length;
                final tiers = honours.fold(0, (sum, h) => sum + h.tier);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    GuildSpace.gutter,
                    GuildSpace.sm,
                    GuildSpace.gutter,
                    GuildSpace.huge,
                  ),
                  children: [
                    Row(
                      children: [
                        const GuildArt(GuildAssets.badgeFlame, height: 50),
                        const SizedBox(width: GuildSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Honours',
                                  style: GuildText.title(GuildTitle.xxl, color: CabinColors.onWood),
                                ),
                              ),
                              Text(
                                '$earned of ${honours.length} earned, $tiers ${tiers == 1 ? 'tier' : 'tiers'} in all.',
                                style: GuildText.aside(GuildType.md, color: CabinColors.onWoodSoft),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: GuildSpace.xxl),
                    for (var i = 0; i < honours.length; i += 3) ...[
                      if (i > 0) const SizedBox(height: GuildSpace.xxl),
                      HonourRail(
                        honours: honours.sublist(i, (i + 3).clamp(0, honours.length)),
                        swingDelay: i,
                        onTap: (h) => showHonour(context, h),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// An honour up close: its tiers, what is left to do for the next one.
Future<void> showHonour(BuildContext context, Honour honour) {
  return showDialog<void>(
    context: context,
    barrierColor: GuildColors.shadow.withValues(alpha: 0.7),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: TornPaper(
          seed: 31,
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Medallion(honour: honour, size: 112),
                const SizedBox(height: GuildSpace.sm),
                Semantics(
                  header: true,
                  child: Text(honour.name, textAlign: TextAlign.center, style: GuildText.title(GuildTitle.xxl)),
                ),
                const SizedBox(height: GuildSpace.xs),
                Text(tierLabel(honour), style: GuildText.label(GuildType.sm, color: GuildColors.inkSoft)),
                const SizedBox(height: GuildSpace.xs),
                TierStars.onPaper(honour: honour, size: 20),
                const SizedBox(height: GuildSpace.lg),
                if (honour.complete)
                  Text(
                    'Every tier earned. The guild has nothing left to teach you here.',
                    textAlign: TextAlign.center,
                    style: GuildText.body(GuildType.md),
                  )
                else ...[
                  Text('Next: ${honour.task}', textAlign: TextAlign.center, style: GuildText.hand(GuildType.lg)),
                  const SizedBox(height: GuildSpace.sm),
                  HonourProgress(honour: honour),
                ],
                const SizedBox(height: GuildSpace.lg),
                const DashedLine(color: GuildColors.tan),
                const SizedBox(height: GuildSpace.md),
                for (final (i, goal) in honour.kind.goals.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Semantics(
                      checked: honour.count >= goal,
                      label: 'Tier ${i + 1}: ${honour.kind.task(goal)}',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          InkCheckbox(checked: honour.count >= goal, enabled: false, size: 22),
                          const SizedBox(width: GuildSpace.md),
                          Expanded(
                            child: Text(
                              honour.kind.task(goal),
                              style: GuildText.body(
                                GuildType.md,
                                color: honour.count >= goal ? GuildColors.ink : GuildColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: GuildSpace.xl),
                GuildButton(label: 'Close', onPressed: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// How far an honour is toward its next tier, as a bar and a count.
class HonourProgress extends StatelessWidget {
  const HonourProgress({super.key, required this.honour});

  final Honour honour;

  @override
  Widget build(BuildContext context) {
    final goal = honour.nextGoal ?? honour.kind.goals.last;
    final shown = honour.count.clamp(0, goal);
    return Semantics(
      label: '$shown of $goal',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(child: GuildProgressBar.onPaper(value: honour.progress)),
          const SizedBox(width: GuildSpace.sm),
          Text('$shown / $goal', style: GuildText.label(GuildType.xs, color: GuildColors.inkSoft)),
        ],
      ),
    );
  }
}
