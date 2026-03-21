import 'package:flame_forge2d/flame_forge2d.dart';
import 'level_data.dart';

// ── Layout ────────────────────────────────────────────────────────────────────
//
//   A single wide flat island. The marble has high linear damping and won't
//   coast across on its own.
//
//   The wave field has a natural resonance period of ~0.703 s (2π/√80).
//   Tapping at that interval builds a charge multiplier (1× → 4×).
//   At full resonance each burst is 4× stronger — enough to sustain the
//   marble against the heavy damping and push it to the far goal.
//
//   Island: gx 0..17, gy 0..5  (18 × 6 tiles, all gz=0)
//   Marble start: grid (1, 2)  = world (2, 4)
//   Goal:         grid (16, 3) = world (32, 6)
//
//   Beat indicator in bottom-left corner pulses at T≈0.7 s — use it as a
//   metronome guide.  Green arc = in rhythm.  Amber arc = charge but off-beat.
// ─────────────────────────────────────────────────────────────────────────────

final _tiles = tilesFromRects([
  [0, 0, 17, 5], // wide flat island
]);

final _heights = mergeHeights([
  flatHeights([[0, 0, 17, 5]], 0.0),
]);

final LevelData level04 = LevelData(
  id: 'level_04',
  name: 'Find the Rhythm',
  hint: 'Watch the ring bottom-left — tap when it pulses for maximum power.',
  marbleStart: Vector2(2, 4),
  goalPosition: Vector2(32, 6),
  parTimeSeconds: 28,
  islandSeed: 404,
  customTiles: _tiles,
  tileHeights: _heights,
  marbleLinearDamping: 2.6,
);
