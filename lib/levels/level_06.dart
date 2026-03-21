import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// ── Layout ────────────────────────────────────────────────────────────────────
//
//   Tilt the phone. Three magnetic waypoints hold the marble in place until
//   you tilt past the unlock threshold (gravity length > 6).  Narrow free
//   corridors connect each waypoint — the marble slides freely on those.
//
//   Magnetic tiles are rendered in electric blue with a crosshair and pulsing
//   ring beacon so they stand out clearly from the free (grey) surface.
//
//   Map (grid coords):
//
//     [Start pad]  →  [corridor A]  →  [Magnet 1]
//                                           ↓ corridor B
//                                      [Magnet 2]
//                                           ↓ corridor C
//                                      [Magnet 3]  →  [goal pad]
//
//   Magnet 1 : grid (7, 2)  — snap, then tilt DOWN  to continue
//   Magnet 2 : grid (7, 9)  — snap, then tilt RIGHT to continue
//   Magnet 3 : grid (14, 9) — snap, then tilt DOWN  to reach goal
//
//   Marble start : grid (1, 2)  → world (2, 4)
//   Goal         : grid (17, 12) → world (34, 24)
// ─────────────────────────────────────────────────────────────────────────────

final _tiles = tilesFromRects([
  [0,  1,  3,  3],   // start pad          (4×3)
  [3,  1,  7,  3],   // corridor A         (5×3) — tilt right toward magnet 1
  [6,  1,  9,  4],   // magnet 1 platform  (4×4, centered on 7,2)
  [6,  3, 10,  4],   // overlap east for smooth entry to corridor B
  [6,  3,  9, 10],   // corridor B         (4×8) — tilt down toward magnet 2
  [5,  8, 10, 11],   // magnet 2 platform  (6×4, centered on 7,9)
  [8,  8, 15, 11],   // corridor C         (8×4) — tilt right toward magnet 3
  [12, 8, 16, 11],   // magnet 3 platform  (5×4, centered on 14,9)
  [14, 9, 18, 13],   // exit corridor down (5×5) — tilt down to goal
  [16, 11, 20, 14],  // goal pad           (5×4)
]);

// Magnetic waypoints in grid coords.
const _magneticSet = {'7,2', '7,9', '14,9'};

final LevelData level06 = LevelData(
  id: 'level_06',
  name: 'Magnetic Fields',
  hint: 'The marble will suddenly lock. Tilt the phone firmly to pull it free.',
  marbleStart: Vector2(2, 4),
  goalPosition: Vector2(36, 24),
  parTimeSeconds: 50,
  islandSeed: 606,
  customTiles: _tiles,
  useGyroscope: true,
  magneticTiles: _magneticSet,
  marbleLinearDamping: 1.0,
);
