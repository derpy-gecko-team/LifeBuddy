import 'package:material_ui/material_ui.dart';

/// Assets used by more than one screen, so the paths live in one place.
abstract final class AppAssets {
  /// The hand-drawn parchment: behind the login form and behind the intro's
  /// wizard, so the hand-over between the two is invisible.
  static const loginBackground = AssetImage('assets/images/login_bg_image.jpeg');
  static const mapBackground = AssetImage('assets/images/map/cartoon_sea_water_texture_top_down.jpg');
}