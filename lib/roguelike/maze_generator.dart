import 'dart:math';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../levels/level_data.dart';
import 'encounter_data.dart';
import 'relic.dart';
import 'relic_school.dart';

/// Generates a roguelike floor as a chain of rooms connected by L-shaped
/// corridors. Height variation between rooms creates natural ramps.
/// Floor 0 is a hand-crafted school showcase layout.
RogueFloorResult generateRogueFloor(int floor, int seed) {
  if (floor == 0) return _generateFloor0();

  final rng = Random(seed);

  final numRooms = (4 + floor * 0.6).floor().clamp(4, 8);

  // ── Build room chain ──────────────────────────────────────────────────────
  final rooms = <_Rect>[];
  int cx = 0, cy = 0;

  for (int i = 0; i < numRooms; i++) {
    final w = 4 + rng.nextInt(floor >= 3 ? 3 : 2); // 4-5 early, 4-6 late
    final h = 4 + rng.nextInt(floor >= 3 ? 3 : 2);
    rooms.add(_Rect(cx - w ~/ 2, cy - h ~/ 2, w, h));
    if (i < numRooms - 1) {
      cx += w ~/ 2 + 3 + rng.nextInt(4); // 3–6 gap between rooms
      cy += rng.nextInt(7) - 3;
    }
  }

  // ── Assign height levels to rooms ─────────────────────────────────────────
  // Adjacent rooms must differ by at least 0.5.
  const heightOptions = [0.0, 0.5, 1.0, 1.5];
  final roomGz = <double>[];
  roomGz.add(0.0); // start room always flat
  for (int i = 1; i < numRooms; i++) {
    final prev = roomGz.last;
    final opts = heightOptions
        .where((h) => (h - prev).abs() >= 0.5)
        .toList();
    roomGz.add(opts[rng.nextInt(opts.length)]);
  }

  // ── Corridor width ────────────────────────────────────────────────────────
  final corridorWidth = floor >= 2 ? 1 : 2;

  // ── Carve tiles and build height map ──────────────────────────────────────
  final tiles = <String>{};
  final tileHeights = <String, double>{};

  for (int i = 0; i < rooms.length; i++) {
    _carveRoomWithHeight(tiles, tileHeights, rooms[i], roomGz[i]);
  }

  // L-shaped corridors with height gradient from room A to room B.
  // On floors 3+, force at least one corridor to be 1-tile wide (narrow bridge).
  bool forcedNarrow = false;
  for (int i = 0; i + 1 < rooms.length; i++) {
    final a = rooms[i];
    final b = rooms[i + 1];
    int cw = corridorWidth;
    if (floor >= 3 && !forcedNarrow && i == numRooms ~/ 2 - 1) {
      cw = 1;
      forcedNarrow = true;
    }
    _carveCorridorWithHeight(
        tiles, tileHeights, a, b, roomGz[i], roomGz[i + 1], cw);
  }

  // ── Marble & goal positions ───────────────────────────────────────────────
  final startRoom = rooms.first;
  final endRoom = rooms.last;

  final marbleGX = startRoom.l + startRoom.w ~/ 2;
  final marbleGY = startRoom.t + startRoom.h ~/ 2;
  final goalGX = endRoom.l + endRoom.w ~/ 2;
  final goalGY = endRoom.t + endRoom.h ~/ 2;

  // ── Hazard holes in rooms (floor 2+) ──────────────────────────────────────
  final hazardHoles = <String>{};
  final spawnKey = '$marbleGX,$marbleGY';
  final goalKey = '$goalGX,$goalGY';

  if (floor >= 2) {
    for (int i = 0; i < rooms.length; i++) {
      final room = rooms[i];
      final numHoles = 1 + rng.nextInt(2); // 1-2 holes per room
      int placed = 0;
      int tries = 0;
      while (placed < numHoles && tries < 30) {
        tries++;
        final hx = room.l + rng.nextInt(room.w);
        final hy = room.t + rng.nextInt(room.h);
        final key = '$hx,$hy';
        if (key == spawnKey || key == goalKey) continue;
        if (hazardHoles.contains(key)) continue;
        // Don't punch holes at room edges (leave at least 1 tile border).
        if (hx == room.l || hx == room.l + room.w - 1) continue;
        if (hy == room.t || hy == room.t + room.h - 1) continue;
        hazardHoles.add(key);
        tiles.remove(key);
        tileHeights.remove(key);
        placed++;
      }
    }
  }

  // ── Crumbling tiles ───────────────────────────────────────────────────────
  final crumblingTiles = <CrumblingTileData>[];
  if (floor >= 2) {
    final numCrumbling = floor >= 3
        ? 5 + rng.nextInt(6) // 5-10
        : 3 + rng.nextInt(3); // 3-5

    // Collect candidate tiles — prefer corridor tiles on floor 2, mix on 3+.
    final candidates = <String>[];
    for (final key in tiles) {
      if (key == spawnKey || key == goalKey) continue;
      if (hazardHoles.contains(key)) continue;
      candidates.add(key);
    }
    candidates.shuffle(rng);

    int placed = 0;
    for (final key in candidates) {
      if (placed >= numCrumbling) break;
      final comma = key.indexOf(',');
      final gx = int.parse(key.substring(0, comma));
      final gy = int.parse(key.substring(comma + 1));
      // On floor 2, only corridors (tiles not inside any room).
      if (floor == 2) {
        bool inRoom = false;
        for (final room in rooms) {
          if (gx >= room.l && gx < room.l + room.w &&
              gy >= room.t && gy < room.t + room.h) {
            inRoom = true;
            break;
          }
        }
        if (inRoom) continue;
      }
      // Check descent hole tiles are also excluded.
      bool isDescentHole = false;
      // (descent holes added below — check center of each room)
      for (final room in rooms.sublist(1, rooms.length - 1)) {
        final dhKey = '${room.l + room.w ~/ 2},${room.t + room.h ~/ 2}';
        if (key == dhKey) { isDescentHole = true; break; }
      }
      if (isDescentHole) continue;

      crumblingTiles.add(CrumblingTileData(
        gx: gx,
        gy: gy,
        gz: tileHeights[key] ?? 0.0,
      ));
      placed++;
    }
  }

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
    crumblingTiles: crumblingTiles.isEmpty ? null : crumblingTiles,
  );

  return RogueFloorResult(levelData: levelData, descentHoles: descentHoles);
}

// ── Floor 0: School Showcase ────────────────────────────────────────────────
// Central platform with four branching paths, each demonstrating a relic school.
// Each path ends with a descent hole that grants a starter relic.
RogueFloorResult _generateFloor0() {
  final tiles = <String>{};
  final tileHeights = <String, double>{};

  // ── Central 5x5 platform at gz=0 ──────────────────────────────────────────
  const centerX = 0, centerY = 0;
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(-2, -2, 5, 5), 0.0);

  // Marble starts at center.
  const marbleGX = 0;
  const marbleGY = 0;

  // ── Wave Path (north from center) ─────────────────────────────────────────
  // 2 tiles wide, 6 tiles long. All gz=0. Exit at far end.
  final waveTiles = <String>[];
  for (int gy = -3; gy >= -8; gy--) {
    for (int dx = -1; dx <= 0; dx++) {
      final key = '${centerX + dx},$gy';
      tiles.add(key);
      tileHeights[key] = 0.0;
      waveTiles.add(key);
    }
  }
  const waveHoleGx = centerX;
  const waveHoleGy = -8;

  // ── Steel Path (east from center) ─────────────────────────────────────────
  // Z-shaped zigzag corridor, ~15 tiles. gz=0 throughout.
  // Segment 1: east 4 tiles at gy=0
  for (int gx = 3; gx <= 6; gx++) {
    final key = '$gx,$centerY';
    tiles.add(key);
    tileHeights[key] = 0.0;
  }
  // Segment 2: diagonal south-east 4 tiles
  for (int i = 0; i < 4; i++) {
    final key = '${7 + i},${1 + i}';
    tiles.add(key);
    tileHeights[key] = 0.0;
  }
  // Segment 3: east 4 tiles at gy=4
  for (int gx = 10; gx <= 14; gx++) {
    final key = '$gx,4';
    tiles.add(key);
    tileHeights[key] = 0.0;
  }
  // Add wall-hugging width (1 tile on each side of segment 3)
  for (int gx = 10; gx <= 14; gx++) {
    tiles.add('$gx,3');
    tileHeights['$gx,3'] = 0.0;
    tiles.add('$gx,5');
    tileHeights['$gx,5'] = 0.0;
  }
  const steelHoleGx = 14;
  const steelHoleGy = 4;

  // ── Ghost Path (south from center) ────────────────────────────────────────
  // Maze with 3 forks, 2 dead ends. ~18 tiles, 1-2 wide corridors.
  // Main path goes south from center.
  // Fork 1 at gy=4: left (dead end) or straight (correct)
  // Fork 2 at gy=7: right (dead end) or straight (correct)
  // Fork 3 at gy=9: straight to exit

  // Main corridor south
  for (int gy = 3; gy <= 11; gy++) {
    final key = '$centerX,$gy';
    tiles.add(key);
    tileHeights[key] = 0.0;
  }
  // Fork 1: dead end to the left at gy=4
  for (int gx = -1; gx >= -3; gx--) {
    tiles.add('$gx,4');
    tileHeights['$gx,4'] = 0.0;
  }
  // Loop-back from dead end 1 (connects back to main at gy=5)
  tiles.add('-3,5');
  tileHeights['-3,5'] = 0.0;
  tiles.add('-2,5');
  tileHeights['-2,5'] = 0.0;
  tiles.add('-1,5');
  tileHeights['-1,5'] = 0.0;

  // Fork 2: dead end to the right at gy=7
  for (int gx = 1; gx <= 3; gx++) {
    tiles.add('$gx,7');
    tileHeights['$gx,7'] = 0.0;
  }
  // Loop-back from dead end 2 (connects back at gy=8)
  tiles.add('3,8');
  tileHeights['3,8'] = 0.0;
  tiles.add('2,8');
  tileHeights['2,8'] = 0.0;
  tiles.add('1,8');
  tileHeights['1,8'] = 0.0;

  const ghostHoleGx = centerX;
  const ghostHoleGy = 11;

  // ── Nature Path (west from center) ────────────────────────────────────────
  // 3 small 3x3 platforms connected by 1-tile bridges.
  // Height variation: gz 0 -> 0.5 -> 0.

  // Platform 1 (gz=0): 3x3 at (-6, -1)
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(-8, -1, 3, 3), 0.0);
  // Bridge from center to platform 1
  for (int gx = -3; gx >= -5; gx--) {
    final key = '$gx,$centerY';
    tiles.add(key);
    tileHeights[key] = 0.0;
  }

  // Platform 2 (gz=0.5): 3x3 at (-13, -1)
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(-13, -1, 3, 3), 0.5);
  // Bridge from platform 1 to platform 2 (ramp 0 -> 0.5)
  for (int gx = -9; gx >= -12; gx--) {
    final key = '$gx,$centerY';
    tiles.add(key);
    final t = (-9 - gx) / 3.0;
    tileHeights[key] = 0.0 + 0.5 * t;
  }

  // Platform 3 (gz=0): 3x3 at (-18, -1)
  _carveRoomWithHeight(tiles, tileHeights, const _Rect(-18, -1, 3, 3), 0.0);
  // Bridge from platform 2 to platform 3 (ramp 0.5 -> 0)
  for (int gx = -14; gx >= -17; gx--) {
    final key = '$gx,$centerY';
    tiles.add(key);
    final t = (-14 - gx) / 3.0;
    tileHeights[key] = 0.5 - 0.5 * t;
  }

  const natureHoleGx = -17;
  const natureHoleGy = centerY;

  // ── Descent holes with starterSchool ──────────────────────────────────────
  final descentHoles = <DescentHole>[
    const DescentHole(
      gx: waveHoleGx,
      gy: waveHoleGy,
      isExit: true,
      starterSchool: RelicSchool.wave,
    ),
    const DescentHole(
      gx: steelHoleGx,
      gy: steelHoleGy,
      isExit: true,
      starterSchool: RelicSchool.steel,
    ),
    const DescentHole(
      gx: ghostHoleGx,
      gy: ghostHoleGy,
      isExit: true,
      starterSchool: RelicSchool.ghost,
    ),
    const DescentHole(
      gx: natureHoleGx,
      gy: natureHoleGy,
      isExit: true,
      starterSchool: RelicSchool.nature,
    ),
  ];

  final levelData = LevelData(
    id: 'rogue_floor_0',
    name: 'The Crucible',
    hint: 'Choose your path. Each grants a starting relic.',
    marbleStart: Vector2(marbleGX * 2.0, marbleGY * 2.0),
    goalPosition: Vector2(-999.0, -999.0), // sentinel — no goal tile
    parTimeSeconds: 120,
    islandSeed: 0,
    customTiles: tiles,
    tileHeights: tileHeights,
    useGyroscope: true,
    waveTileKeys: waveTiles.isNotEmpty ? Set<String>.from(waveTiles) : null,
  );

  return RogueFloorResult(
    levelData: levelData,
    descentHoles: descentHoles,
  );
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

/// L-shaped corridor from the right edge of [a] to the left edge of [b],
/// with gz linearly interpolated from [gzA] to [gzB].
/// [width] controls the corridor thickness (1 or 2 tiles).
void _carveCorridorWithHeight(
    Set<String> tiles,
    Map<String, double> heights,
    _Rect a,
    _Rect b,
    double gzA,
    double gzB,
    [int width = 2]) {
  final ax = a.l + a.w; // start x (right edge of a)
  final bx = b.l; // end x (left edge of b)
  final ay = a.t + a.h ~/ 2; // y midpoint of a
  final by = b.t + b.h ~/ 2; // y midpoint of b

  // Horizontal run from ax to bx.
  final hLen = (bx - ax).clamp(1, 999);
  for (int gx = ax; gx <= bx; gx++) {
    final t = (gx - ax) / hLen;
    final gz = gzA + (gzB - gzA) * t;
    for (int dy = 0; dy < width; dy++) {
      tiles.add('$gx,${ay + dy}');
      heights['$gx,${ay + dy}'] = gz;
    }
  }

  // Vertical run from ay to by at bx.
  final minY = min(ay, by);
  final maxY = max(ay, by);
  for (int gy = minY; gy <= maxY; gy++) {
    for (int dx = 0; dx < width; dx++) {
      tiles.add('${bx + dx},$gy');
      heights.putIfAbsent('${bx + dx},$gy', () => gzB);
    }
  }
}

class _Rect {
  final int l, t, w, h;
  const _Rect(this.l, this.t, this.w, this.h);
}

// CrumblingTileData is defined in level_data.dart (re-exported via that import).
