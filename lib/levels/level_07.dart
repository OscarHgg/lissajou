import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// ── Layout ────────────────────────────────────────────────────────────────────
//
//   Two platforms separated by a 2-tile gap.  The gap contains bridge tiles
//   that appear as dark chasms until wave interference activates them.
//
//   Left platform  : marble starts here (world 4,8 = grid 2,4)
//   Bridge gap     : grid gx 8..9, gy 2..6  (2 columns × 5 rows)
//   Right platform : goal lives here  (world 30,8 = grid 15,4)
//
//   Mechanic — wave interference bridge:
//     Each tap fires a wave pulse costing one charge (2 max, refills 3.5s each).
//     Taps alternate between field A and field B.
//     When BOTH fields register enough amplitude at a bridge tile it activates:
//     the chasm lights up and the marble can cross for 2.5 seconds.
//     Time two pulses to reach the gap together to open the bridge.
//
// ─────────────────────────────────────────────────────────────────────────────

final _tiles = tilesFromRects([
  // Left platform
  [0, 0, 7, 8],
  // Right platform
  [10, 0, 17, 8],
]);

// The bridge gap sits between gx=8..9, gy=2..6.
// These tiles are NOT in _tiles — the marble falls without an active bridge.
final _bridgeTiles = <String>{
  '8,2', '8,3', '8,4', '8,5', '8,6',
  '9,2', '9,3', '9,4', '9,5', '9,6',
};

final LevelData level07 = LevelData(
  id: 'level_07',
  name: 'Bridge',
  hint: 'Tap twice — alternate pulses A and B. When both arrive together, the bridge opens.',
  marbleStart: Vector2(4, 8),
  goalPosition: Vector2(30, 8),
  parTimeSeconds: 45,
  islandSeed: 707,
  customTiles: _tiles,
  useInterference: true,
  bridgeTiles: _bridgeTiles,
  marbleLinearDamping: 1.2,
);
