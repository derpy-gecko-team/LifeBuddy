import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what a tapped tile is, with a button that calls [onOpenJourney]:
/// "Open journey" while it is active, "View journey" once it is completed.
Future<void> showTileSheet(
  BuildContext context,
  HexTile tile, {
  required ValueChanged<HexTile> onOpenJourney,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.parchmentLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => _TileSheet(
      tile: tile,
      onOpenJourney: () {
        Navigator.of(sheetContext).pop();
        onOpenJourney(tile);
      },
    ),
  );
}

class _TileSheet extends StatelessWidget {
  const _TileSheet({required this.tile, required this.onOpenJourney});

  final HexTile tile;
  final VoidCallback onOpenJourney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completed = tile.status == JourneyStatus.completed;
    final progressText = tile.totalQuests == 0
        ? 'No quests yet'
        : '${tile.completedQuests} of ${tile.totalQuests} quests done';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tile.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: tile.progress,
                minHeight: 10,
                color: completed ? AppColors.gold : AppColors.indigo,
                backgroundColor: AppColors.parchmentDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(progressText, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            if (completed) ...[
              Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.wood),
                  const SizedBox(width: 8),
                  Text('Journey completed', style: theme.textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: 12),
              // A finished journey can still be looked back on.
              OutlinedButton(
                onPressed: onOpenJourney,
                child: const Text('View journey'),
              ),
            ] else
              // Opens this journey's page in the Guild Hall.
              FilledButton(
                onPressed: onOpenJourney,
                child: const Text('Open journey'),
              ),
          ],
        ),
      ),
    );
  }
}