import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// Hand-crafted intro path: three short segments with two turns.
// Grid coords (world = grid × 2). Width ~3 tiles throughout.
//
//   [A: →→→→→]
//              ↓ turn 1
//         [B: ↓↓↓↓↓]
//                   → turn 2
//              [C: →→→→→] ★
//
final _introTiles = tilesFromRects([
  [-1,  -1,  8,  1], // Segment A — head right
  [ 5,   0,  7,  5], // Turn 1
  [ 5,   4,  7, 10], // Segment B — head down
  [ 6,   8, 11, 10], // Turn 2
  [10,   8, 17, 10], // Segment C — head right to goal
]);

final LevelData level01 = LevelData(
  id: 'level_01',
  name: 'First Roll',
  hint: 'Tap anywhere to push the marble. Reach the glowing tile.',
  marbleStart: Vector2(0, 0),
  goalPosition: Vector2(32, 18),
  parTimeSeconds: 30,
  islandSeed: 42,
  customTiles: _introTiles,
);
