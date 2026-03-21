import 'package:flame_forge2d/flame_forge2d.dart';

class LevelData {
  final String id;
  final String name;
  final String hint;
  final Vector2 marbleStart;
  final Vector2 goalPosition;
  final int parTimeSeconds;
  final int islandSeed;
  /// If non-null, overrides procedural generation with a hand-crafted tile set.
  /// Each entry is "$gx,$gy" in grid coordinates (world / 2).
  final Set<String>? customTiles;

  /// Optional per-tile static height (gz). Missing tiles default to gz=0.
  /// Keys are "$gx,$gy" in grid coordinates.
  final Map<String, double>? tileHeights;

  /// If true, world gravity follows the device's physical tilt.
  /// Tapping is disabled; the wave field is not created.
  final bool useGyroscope;

  /// Tiles where the marble snaps and is held until the player tilts past the
  /// unlock threshold. Keys are "$gx,$gy" in grid coordinates.
  final Set<String>? magneticTiles;

  /// Override the marble's linear damping for this level (null = default 0.6).
  final double? marbleLinearDamping;

  /// If true, taps fire wave pulses that alternate between two fields (A/B).
  /// Constructive interference at a bridge tile activates it; the marble can
  /// cross while active. Charges limit how often the player can tap.
  final bool useInterference;

  /// Grid positions of bridge tiles — gaps in the island that become passable
  /// when both wave fields crest simultaneously above the threshold.
  /// Keys are "$gx,$gy" in grid coordinates.
  final Set<String>? bridgeTiles;

  /// Crumbling tiles that fall away after the marble rolls over them.
  final List<CrumblingTileData>? crumblingTiles;

  /// Tile keys for the Wave Path on Floor 0 — used to create a demo wave field.
  final Set<String>? waveTileKeys;

  LevelData({
    required this.id,
    required this.name,
    required this.hint,
    required this.marbleStart,
    required this.goalPosition,
    required this.parTimeSeconds,
    required this.islandSeed,
    this.customTiles,
    this.tileHeights,
    this.useGyroscope = false,
    this.magneticTiles,
    this.marbleLinearDamping,
    this.useInterference = false,
    this.bridgeTiles,
    this.crumblingTiles,
    this.waveTileKeys,
  });
}

/// Builds a Set<String> tile set from a list of axis-aligned rectangles.
/// Each rect is [gxMin, gyMin, gxMax, gyMax] in grid units.
Set<String> tilesFromRects(List<List<int>> rects) {
  final tiles = <String>{};
  for (final r in rects) {
    for (int gx = r[0]; gx <= r[2]; gx++) {
      for (int gy = r[1]; gy <= r[3]; gy++) {
        tiles.add('$gx,$gy');
      }
    }
  }
  return tiles;
}

/// All tiles in the given rects share a flat gz value.
Map<String, double> flatHeights(List<List<int>> rects, double gz) {
  final map = <String, double>{};
  for (final r in rects) {
    for (int gx = r[0]; gx <= r[2]; gx++) {
      for (int gy = r[1]; gy <= r[3]; gy++) {
        map['$gx,$gy'] = gz;
      }
    }
  }
  return map;
}

/// Ramp in the x direction: gz interpolates linearly from [fromGz] to [toGz]
/// across gx = gxMin..gxMax, for all gy = gyMin..gyMax.
Map<String, double> rampXHeights(
    int gxMin, int gyMin, int gxMax, int gyMax, double fromGz, double toGz) {
  final map = <String, double>{};
  final steps = gxMax - gxMin;
  for (int gx = gxMin; gx <= gxMax; gx++) {
    final t = steps == 0 ? 0.0 : (gx - gxMin) / steps;
    final gz = fromGz + (toGz - fromGz) * t;
    for (int gy = gyMin; gy <= gyMax; gy++) {
      map['$gx,$gy'] = gz;
    }
  }
  return map;
}

/// Merge multiple height maps; later entries override earlier ones.
Map<String, double> mergeHeights(List<Map<String, double>> maps) {
  final result = <String, double>{};
  for (final m in maps) {
    result.addAll(m);
  }
  return result;
}

/// Data for a crumbling tile — a floor tile that falls away after the marble
/// rolls over it.
class CrumblingTileData {
  final int gx;
  final int gy;
  final double gz;

  const CrumblingTileData({required this.gx, required this.gy, required this.gz});
}
