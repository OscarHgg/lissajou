import 'package:flame_forge2d/flame_forge2d.dart';
import '../levels/level_data.dart';
import 'relic.dart';
import 'relic_school.dart';

enum EnemyType { sentinel, specter, orbiter, anchor }

class EnemySpawn {
  final EnemyType type;
  final Vector2 gridPos; // grid coords (world / 2)

  const EnemySpawn(this.type, this.gridPos);
}

/// A descent hole on the main roguelike floor.
/// Falling in triggers an encounter arena. The marble never returns —
/// clearing the encounter always advances to the next floor.
class DescentHole {
  final int gx;
  final int gy;
  final int encounterSeed;
  final RelicType? reward; // null for exit holes
  final bool isExit;

  /// Non-null only for Floor 0 school showcase holes — grants the starter
  /// relic from the chosen school when the marble falls in.
  final RelicSchool? starterSchool;

  const DescentHole({
    required this.gx,
    required this.gy,
    this.encounterSeed = 0,
    this.reward,
    this.isExit = false,
    this.starterSchool,
  });
}

/// The data for one encounter arena.
class EncounterData {
  /// Arena tile keys "$gx,$gy" (coords 0–11 × 0–9).
  final Set<String> tiles;

  /// Where the marble enters the arena (world coords).
  final Vector2 marbleEntry;

  /// Exit tile position (world coords) — reach this to clear the encounter.
  final Vector2 exitPosition;

  final List<EnemySpawn> enemies;
  final RelicType reward;

  const EncounterData({
    required this.tiles,
    required this.marbleEntry,
    required this.exitPosition,
    required this.enemies,
    required this.reward,
  });
}

/// Result of generating a roguelike floor — level data plus optional holes.
class RogueFloorResult {
  final LevelData levelData;
  final List<DescentHole> descentHoles;

  const RogueFloorResult({required this.levelData, required this.descentHoles});
}
