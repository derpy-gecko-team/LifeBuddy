import 'package:lifebuddy/map/state/map_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Makes the [MapController] reachable from any screen:
///
///     final map = MapScope.of(context);
class MapScope extends InheritedWidget {
  const MapScope({super.key, required this.controller, required super.child});

  final MapController controller;

  static MapController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MapScope>();
    assert(scope != null, 'No MapScope found above this context');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(MapScope oldWidget) =>
      controller != oldWidget.controller;
}