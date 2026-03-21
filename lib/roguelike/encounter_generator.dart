import 'dart:math';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'encounter_data.dart';
import 'relic.dart';

EnemyType _pickEnemyType(Random rng, int floor) {
  if (floor >= 3) {
    const types = [EnemyType.sentinel, EnemyType.specter, EnemyType.orbiter, EnemyType.anchor];
    return types[rng.nextInt(types.length)];
  }
  return rng.nextBool() ? EnemyType.sentinel : EnemyType.specter;
}

/// Generates a 12×10 encounter arena for the given floor depth and seed.
/// The marble enters at the left edge (gx=0) and exits at the right (gx=11),
/// both at the vertical centre (gy=5).
EncounterData generateEncounter(int floor, int seed, RelicType reward) {
  final rng = Random(seed);
  const w = 12;
  const h = 10;

  final tiles = <String>{};
  for (int gx = 0; gx < w; gx++) {
    for (int gy = 0; gy < h; gy++) {
      tiles.add('$gx,$gy');
    }
  }

  // Punch 2×2 obstacle holes — scales with floor depth.
  final numObstacles = (1 + floor * 0.4).floor().clamp(1, 4);
  for (int i = 0; i < numObstacles; i++) {
    final ox = 2 + rng.nextInt(w - 5);
    final oy = 1 + rng.nextInt(h - 3);
    for (int dx = 0; dx < 2; dx++) {
      for (int dy = 0; dy < 2; dy++) {
        tiles.remove('${ox + dx},${oy + dy}');
      }
    }
  }

  // Entry and exit are always passable.
  const entryGx = 0;
  const entryGy = h ~/ 2;
  const exitGx = w - 1;
  const exitGy = h ~/ 2;
  tiles.add('$entryGx,$entryGy');
  tiles.add('$exitGx,$exitGy');

  // Enemies — scale with floor.
  final numEnemies = (1 + floor * 0.5).floor().clamp(1, 4);
  final enemies = <EnemySpawn>[];
  for (int i = 0; i < numEnemies; i++) {
    final type = _pickEnemyType(rng, floor);
    int ex, ey;
    int tries = 0;
    do {
      ex = 2 + rng.nextInt(w - 4);
      ey = 1 + rng.nextInt(h - 2);
      tries++;
    } while (tries < 20 &&
        (!tiles.contains('$ex,$ey') ||
            enemies.any((e) =>
                (e.gridPos.x - ex).abs() < 2 &&
                (e.gridPos.y - ey).abs() < 2)));
    enemies.add(EnemySpawn(type, Vector2(ex.toDouble(), ey.toDouble())));
  }

  return EncounterData(
    tiles: tiles,
    marbleEntry: Vector2(entryGx * 2.0, entryGy * 2.0),
    exitPosition: Vector2(exitGx * 2.0, exitGy * 2.0),
    enemies: enemies,
    reward: reward,
  );
}
