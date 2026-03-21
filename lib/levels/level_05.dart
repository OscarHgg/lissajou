import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// ── Layout ────────────────────────────────────────────────────────────────────
//
//   Tilt the phone — no tapping. Gravity follows the device's physical tilt.
//
//   The path is an S-shape of three narrow corridors separated by open
//   recovery pads.  Each corridor requires a different tilt direction:
//
//     1. East corridor  (gx 4..9,  gy 2..3)  — tilt device RIGHT
//     2. South corridor (gx 9..10, gy 3..9)  — tilt device FORWARD (top away)
//     3. East corridor  (gx 10..16, gy 9..10) — tilt device RIGHT again
//
//   Recovery pads give room to stop and reorient between segments.
//   Corridor width = 2 tiles; marble diameter ≈ 0.6 grid units → snug but fair.
//
//   Iso screen orientation reminder (bottom-right corner indicator):
//     dot RIGHT   → device tilted right
//     dot DOWN    → device tilted forward (top away from you)
//     dot centered → device flat
//
//   Marble start: grid (1,2) = world (2,4)
//   Goal:         grid (14,9) = world (28,18)
// ─────────────────────────────────────────────────────────────────────────────

final _tiles = tilesFromRects([
  [0,  1,  3,  4],   // start pad        (4×4)
  [3,  2,  9,  3],   // east corridor 1  (7×2)
  [8,  1, 11,  5],   // recovery pad 1   (4×5)
  [9,  4, 10,  9],   // south corridor   (2×6)
  [8,  8, 12, 11],   // recovery pad 2   (5×4)
  [11, 9, 16, 10],   // east corridor 2  (6×2)
  [15, 8, 18, 11],   // goal pad         (4×4)
]);

final LevelData level05 = LevelData(
  id: 'level_05',
  name: 'Tilt and Thread',
  hint: 'Each corridor needs a different tilt. Check the dot indicator bottom-right.',
  marbleStart: Vector2(2, 4),
  goalPosition: Vector2(32, 18),
  parTimeSeconds: 40,
  islandSeed: 505,
  customTiles: _tiles,
  useGyroscope: true,
  marbleLinearDamping: 0.9,
);
