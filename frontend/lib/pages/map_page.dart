import 'package:lifebuddy/guildhall/widgets/guild_feedback.dart';
import 'package:lifebuddy/map/data/hex_tile.dart';
import 'package:lifebuddy/map/state/map_controller.dart';
import 'package:lifebuddy/map/state/map_scope.dart';
import 'package:lifebuddy/map/widgets/hex_map_view.dart';
import 'package:lifebuddy/map/widgets/tile_sheet.dart';
import 'package:lifebuddy/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lifebuddy/guildhall/theme/guild_theme.dart';
import 'package:lifebuddy/theme/app_assets.dart';


class MapPage extends StatefulWidget {
  const MapPage({super.key, this.onOpenBuddy, this.onOpenJourney});

  final VoidCallback? onOpenBuddy;

  /// Opens a tile's journey in the Guild Hall, by the journey's id.
  final ValueChanged<String>? onOpenJourney;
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

  /// A tile is a journey: the same id the Guild Hall knows it by.
  void _openJourney(HexTile tile) => widget.onOpenJourney?.call('${tile.id}');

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
              Positioned.fill(
                child: Image(
                  image: AppAssets.mapBackground,
                  fit: BoxFit.cover,
                  // A wrong file name shows plain parchment instead of breaking the page.
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(color: AppColors.parchment),
                ),
              ),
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

  Widget _note({
    required String title,
    required String message,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: GuildSpace.gutter),
      child: Center(
        child: GuildNote(title: title, message: message, action: action),
      ),
    );
  }

  Widget _content(MapController controller) {
    switch (controller.state) {
      case MapLoad.idle:
      case MapLoad.loading:
        return const Center(child: CircularProgressIndicator());
      case MapLoad.failed:
        return _note(
          title: 'Couldn’t load your map',
          message: controller.error ?? 'Something went wrong. Please try again.',
          action: GuildButton(label: 'Try again', onPressed: controller.load),
        );
      case MapLoad.ready:
        if (controller.tiles.isEmpty) {
          return _note(
            title: 'Your map is blank',
            message: 'Tell your Buddy what you want to do and your first tile '
                'will appear here.',
            action: widget.onOpenBuddy == null
                ? null
                : GuildButton(
                    label: 'Talk to your Buddy',
                    onPressed: widget.onOpenBuddy,
                  ),
          );
        }
        return HexMapView(tiles: controller.tiles, onTileTap: _onTileTap);
    }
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