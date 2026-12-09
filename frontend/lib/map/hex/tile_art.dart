/// Which picture a tile gets, by its `tileType`.
///
/// Pictures are pointy-top hexagons. Register the folder in pubspec.yaml:
///     - assets/images/tiles/
const tileArt = <String, String>{
  'GENERAL': 'assets/images/tiles/general.png',
};

/// The asset path for [tileType], or null if none is registered.
String? tileArtFor(String tileType) => tileArt[tileType.toUpperCase()];