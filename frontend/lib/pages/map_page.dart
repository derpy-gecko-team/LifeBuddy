import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/state/map_controller.dart';
import 'package:lifebuddy/map/state/map_scope.dart';
import 'package:lifebuddy/map/widgets/hex_map_view.dart';
import 'package:lifebuddy/map/widgets/tile_sheet.dart';
import 'package:lifebuddy/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  MapController? _controller;
  bool _wasVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = _controller ??= MapScope.of(context);

    // The tab bar keeps this page alive while other tabs show, and switches
    // its ticker mode off. Coming back to the tab is when we pick up tiles the
    // guide added meanwhile (until a websocket does that for us).
    final visible = TickerMode.of(context);
    if (visible && !_wasVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.refreshIfStale();
      });
    }
    _wasVisible = visible;
  }

  void _onTileTap(HexTile tile) {
    showTileSheet(context, tile, onOpenJourney: _openJourney);
  }

  /// Placeholder until the journey page exists.
  void _openJourney(HexTile tile) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('“${tile.title}” will open in the Guild Hall soon.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;

    return Scaffold(
      backgroundColor: AppColors.parchment,
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final showBanner =
              controller.error != null && controller.tiles.isNotEmpty;
          return Stack(
            children: [
              Positioned.fill(child: _content(controller)),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: IconButton(
                      tooltip: 'Refresh map',
                      onPressed:
                          controller.isRefreshing ? null : controller.load,
                      style: IconButton.styleFrom(
                        backgroundColor:
                            AppColors.parchmentLight.withValues(alpha: 0.9),
                      ),
                      icon: controller.isRefreshing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ),
                ),
              ),
              if (showBanner)
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _ErrorBanner(
                        message: controller.error!,
                        onRetry: controller.load,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _content(MapController controller) {
    switch (controller.state) {
      case MapLoad.idle:
      case MapLoad.loading:
        return const Center(child: CircularProgressIndicator());
      case MapLoad.failed:
        return _Message(
          text: controller.error ?? 'Could not load your map.',
          actionLabel: 'Try again',
          onAction: controller.load,
        );
      case MapLoad.ready:
        if (controller.tiles.isEmpty) {
          return const _Message(
            text: 'Your map is empty. Talk to your Buddy about a goal and '
                'your first tile will appear here.',
          );
        }
        return HexMapView(tiles: controller.tiles, onTileTap: _onTileTap);
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(160, 48),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.night.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.parchmentLight),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: AppColors.gold),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}