import 'dart:math';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../levels/level_data.dart';
import 'encounter_data.dart';
import 'relic.dart';

/// Generates a roguelike floor as a chain of small rooms connected by 1-tile-wide
/// L-shaped corridors. Height variation between rooms creates natural ramps.
/// Floor 0 is a hand-crafted introductory layout.
RogueFloorResult generateRogueFloor(int floor, int seed) {
  if (floor == 0) return _generateFloor0();

  final rng = Random(seed);

  final numRooms = (3 + (floor * 0.4).floor()).clamp(3, 7);

  // ── Build room chain ──────────────────────────────────────────────────────
  final rooms = <_Rect>[];
  int cx = 0, cy = 0;

  for (int i = 0; i < numRooms; i++) {
    final w = 3 + rng.nextInt(2); // 3–4 tiles wide
    final h = 3 + rng.nextInt(2); // 3–4 tiles tall
    rooms.add(_Rect(cx - w ~/ 2, cy - h ~/ 2, w, h));
    if (i < numRooms - 1) {
      cx += w ~/ 2 + 3 + rng.nextInt(4); // 3–6 gap between rooms
      cy += rng.nextInt(7) - 3;
    }
  }

  // ── Assign height levels to rooms ─────────────────────────────────────────
  // Alternate heights so adjacent rooms differ, creating ramps on every path.
  const heightOptions = [0.0, 0.5, 1.0];
  final roomGz = <double>[];
  roomGz.add(0.0); // start room always flat
  for (int i = 1; i < numRooms; i++) {
    final prev = roomGz.last;
    final opts = heightOptions.where((h) => (h - prev).abs() > 0.01).toList();
    roomGz.add(opts[rng.nextInt(opts.length)]);
  }

  // ── Carve tiles and build height map ──────────────────────────────────────
  final tiles = <String>{};
  final tileHeights = <String, double>{};

  for (int i = 0; i < rooms.length; i++) {
    _carveRoomWithHeight(tiles, tileHeights, rooms[i], roomGz[i]);
  }

  // 1-tile-wide L-shaped corridors with height gradient from room A to room B.
  for (int i = 0; i + 1 < rooms.length; i++) {
    final a = rooms[i];
    final b = rooms[i + 1];
    _carveCorridorWithHeight(
        tiles, tileHeights, a, b, roomGz[i], roomGz[i + 1]);
  }

  // ── Marble & goal positions ───────────────────────────────────────────────
  final startRoom = rooms.first;
  final endRoom   = rooms.last;

  final marbleGX = startRoom.l + startRoom.w ~/ 2;
  final marbleGY = startRoom.t + startRoom.h ~/ 2;
  final goalGX   = endRoom.l + endRoom.w ~/ 2;
  final goalGY   = endRoom.t + endRoom.h ~/ 2;

  // ── Descent holes ─────────────────────────────────────────────────────────
  final descentHoles = <DescentHole>[];
  final midRooms = rooms.sublist(1, rooms.length - 1).toList();
  midRooms.shuffle(rng);

  const rewardCycle = [
    RelicType.tileChisel,
    RelicType.magnetism,
    RelicType.groovedShell,
    RelicType.denseCore,
    RelicType.resonantSkin,
  ];

  final holeCount = min(midRooms.length, 1 + (floor ~/ 3));
  for (int i = 0; i < holeCount; i++) {
    final room = midRooms[i];
    descentHoles.add(DescentHole(
      gx: room.l + room.w ~/ 2,
      gy: room.t + room.h ~/ 2,
      encounterSeed: seed ^ (i * 0x5F3759DF),
      reward: rewardCycle[(floor + i) % rewardCycle.length],
    ));
  }

  // Exit descent hole at the end room center (replaces goal tile).
  descentHoles.add(DescentHole(
    gx: goalGX,
    gy: goalGY,
    isExit: true,
  ));

  final levelData = LevelData(
    id: 'rogue_floor_$floor',
    name: 'Floor ${floor + 1}',
    hint: '',
    marbleStart: Vector2(marbleGX * 2.0, marbleGY * 2.0),
    goalPosition: Vector2(-999.0, -999.0), // sentinel — no goal tile
    parTimeSeconds: 50 + floor * 10,
    islandSeed: seed,
    customTiles: tiles,
    tileHeights: tileHeights,
    useGyroscope: true,
  );

  return RogueFloorResult(levelData: levelData, descentHoles: descentHoles);
}

// ── Floor 0: hand-crafted introduction ───────────────────────────────────────
// A gentle straight path: flat entry room → ramp up → elevated mid room →
// ramp down → flat exit room. Teaches tilt and introduces the ramp mechanic
// with no descent holes to distract.
RogueFloorResult _generateFloor0() {
  final tiles = <String>{};
  final tileHeights = <String, double>{};

  // Entry room — flat (gz = 0)
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(0, -1, 4, 3), 0.0);

  // Ramp corridor going right and up (gz 0 → 0.5)
  _carveCorridorWithHeight(
      tiles, tileHeights,
      const _Rect(0, -1, 4, 3),
      const _Rect(8, -1, 4, 3),
      0.0, 0.5);

  // Mid room — elevated (gz = 0.5)
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(8, -1, 4, 3), 0.5);

  // Ramp corridor going right and back down (gz 0.5 → 0)
  _carveCorridorWithHeight(
      tiles, tileHeights,
      const _Rect(8, -1, 4, 3),
      const _Rect(16, -1, 4, 3),
      0.5, 0.0);

  // Exit room — flat again (gz = 0)
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(16, -1, 4, 3), 0.0);

  // Exit descent hole at the end room center (replaces goal tile).
  const exitHole = DescentHole(gx: 18, gy: 0, isExit: true);

  final levelData = LevelData(
    id: 'rogue_floor_0',
    name: 'Floor 1',
    hint: 'Tilt to roll. Reach the glowing edge.',
    marbleStart: Vector2(2.0 * 2.0, 0.0 * 2.0),
    goalPosition: Vector2(-999.0, -999.0), // sentinel — no goal tile
    parTimeSeconds: 60,
    islandSeed: 0,
    customTiles: tiles,
    tileHeights: tileHeights,
    useGyroscope: true,
  );

  return RogueFloorResult(levelData: levelData, descentHoles: [exitHole]);
}

// ── Helpers ──────────────────────────────────────────────────────────────────

void _carveRoomWithHeight(
    Set<String> tiles, Map<String, double> heights, _Rect r, double gz) {
  for (int gx = r.l; gx < r.l + r.w; gx++) {
    for (int gy = r.t; gy < r.t + r.h; gy++) {
      tiles.add('$gx,$gy');
      heights['$gx,$gy'] = gz;
    }
  }
}

/// 2-tile-wide L-shaped corridor from the right edge of [a] to the left edge
/// of [b], with gz linearly interpolated from [gzA] to [gzB].
/// Width 2 gives the marble room to manoeuvre while still feeling narrow.
void _carveCorridorWithHeight(
    Set<String> tiles,
    Map<String, double> heights,
    _Rect a,
    _Rect b,
    double gzA,
    double gzB) {
  final ax = a.l + a.w;     // start x (right edge of a)
  final bx = b.l;            // end x (left edge of b)
  final ay = a.t + a.h ~/ 2; // y midpoint of a
  final by = b.t + b.h ~/ 2; // y midpoint of b

  // Horizontal run from ax to bx, 2 tiles tall centred on ay.
  final hLen = (bx - ax).clamp(1, 999);
  for (int gx = ax; gx <= bx; gx++) {
    final t = (gx - ax) / hLen;
    final gz = gzA + (gzB - gzA) * t;
    for (int dy = 0; dy < 2; dy++) {
      tiles.add('$gx,${ay + dy}');
      heights['$gx,${ay + dy}'] = gz;
    }
  }

  // Vertical run from ay to by at bx, 2 tiles wide — all at gzB.
  final minY = min(ay, by);
  final maxY = max(ay, by);
  for (int gy = minY; gy <= maxY; gy++) {
    for (int dx = 0; dx < 2; dx++) {
      tiles.add('${bx + dx},$gy');
      heights.putIfAbsent('${bx + dx},$gy', () => gzB);
    }
  }
}

class _Rect {
  final int l, t, w, h;
  const _Rect(this.l, this.t, this.w, this.h);
}
