import 'dart:math';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'encounter_data.dart';
import 'relic.dart';

EnemyType _pickEnemyType(Random rng, int floor) {
  if (floor >= 3) {
    return [EnemyType.sentinel, EnemyType.specter, EnemyType.orbiter, EnemyType.anchor][rng.nextInt(4)];
  } else if (floor >= 2) {
    return [EnemyType.sentinel, EnemyType.specter, EnemyType.orbiter][rng.nextInt(3)];
  }
  return rng.nextBool() ? EnemyType.sentinel : EnemyType.specter;
}

/// Generates an encounter arena for the given floor depth and seed.
/// Arena size scales with floor depth.
EncounterData generateEncounter(int floor, int seed, RelicType reward) {
  final rng = Random(seed);
  final w = (12 + floor * 0.8).floor().clamp(12, 16);
  final h = (10 + floor * 0.4).floor().clamp(10, 12);

  final tiles = <String>{};
  for (int gx = 0; gx < w; gx++) {
    for (int gy = 0; gy < h; gy++) {
      tiles.add('$gx,$gy');
    }
  }

  // Punch 2x2 obstacle holes — scales with floor depth.
  final numObstacles = (2 + floor * 0.6).floor().clamp(2, 5);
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
  final entryGx = 0;
  final entryGy = h ~/ 2;
  final exitGx = w - 1;
  final exitGy = h ~/ 2;
  tiles.add('$entryGx,$entryGy');
  tiles.add('$exitGx,$exitGy');

  // Enemies — scale with floor.
  final numEnemies = (2 + floor * 0.7).floor().clamp(2, 6);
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
