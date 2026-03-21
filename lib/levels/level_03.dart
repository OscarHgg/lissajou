import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// ── Layout ────────────────────────────────────────────────────────────────────
//
//   High (gz=1)    Ramp1 (1→0.5)   Mid (gz=0.5)   Ramp2 (0.5→0)   Low (gz=0)
//   ┌──────┐        ┌───────┐       ┌──────┐        ┌───────┐       ┌──────┐
//   │ 0..3 │        │ 4..6  │       │ 7..9 │        │10..12 │       │13..16│
//   │ 0..4 │────────│ 1..3  │───────│ 0..4 │────────│ 1..3  │───────│ 0..4 │
//   └──────┘        └───────┘       └──────┘        └───────┘       └──────┘
//
//   Marble start: grid(1,2) = world(2,4) on high platform (gz=1)
//   Goal:         grid(15,2) = world(30,4) on low platform (gz=0)
//
//   Challenge: two momentum traps. The player must slow the marble at each
//   ramp or it overshoots and falls off the mid/low platform edges. The
//   second descent is steeper than it looks — plan ahead.
// ─────────────────────────────────────────────────────────────────────────────

final _tiles = tilesFromRects([
  [0,  0,  3, 4],  // high platform
  [4,  1,  6, 3],  // ramp 1 (narrow)
  [7,  0,  9, 4],  // mid platform
  [10, 1, 12, 3],  // ramp 2 (narrow)
  [13, 0, 16, 4],  // low platform
]);

final _heights = mergeHeights([
  flatHeights([[0, 0, 3, 4]], 1.0),
  rampXHeights(4, 1, 6, 3, 1.0, 0.5),
  flatHeights([[7, 0, 9, 4]], 0.5),
  rampXHeights(10, 1, 12, 3, 0.5, 0.0),
  flatHeights([[13, 0, 16, 4]], 0.0),
]);

final LevelData level03 = LevelData(
  id: 'level_03',
  name: 'Two Steps Down',
  hint: 'Tap ahead of the marble to brake. Two ramps — plan each one.',
  marbleStart: Vector2(2, 4),
  goalPosition: Vector2(30, 4),
  parTimeSeconds: 50,
  islandSeed: 271,
  customTiles: _tiles,
  tileHeights: _heights,
);
