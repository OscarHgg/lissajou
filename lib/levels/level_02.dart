import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// ── Layout ────────────────────────────────────────────────────────────────────
//
//   High platform (gz=1)   Ramp (gz 1→0)   Low platform (gz=0)
//   ┌─────────────┐         ┌───────┐       ┌─────────────┐
//   │  gx 0..4    │         │ gx    │       │  gx 8..12   │
//   │  gy 0..5    │─────────│ 5..7  │───────│  gy 0..5    │
//   │             │         │gy 2..3│       │             │
//   └─────────────┘         └───────┘       └─────────────┘
//
//   Marble start: grid(1,2) = world(2,4) on high platform
//   Goal:         grid(11,3) = world(22,6) on low platform
//
//   Challenge: guide the marble off the high platform, through the narrow
//   2-tile-wide ramp without falling sideways, then slow it to the goal.
// ─────────────────────────────────────────────────────────────────────────────

final _tiles = tilesFromRects([
  [0, 0, 4, 5],  // high platform
  [5, 2, 7, 3],  // narrow ramp connector
  [8, 0, 12, 5], // low platform
]);

final _heights = mergeHeights([
  flatHeights([[0, 0, 4, 5]], 1.0),
  rampXHeights(5, 2, 7, 3, 1.0, 0.0),
  flatHeights([[8, 0, 12, 5]], 0.0),
]);

final LevelData level02 = LevelData(
  id: 'level_02',
  name: 'The Drop',
  hint: 'Tap the far side to slow the marble before the edge.',
  marbleStart: Vector2(2, 4),
  goalPosition: Vector2(22, 6),
  parTimeSeconds: 35,
  islandSeed: 137,
  customTiles: _tiles,
  tileHeights: _heights,
);
