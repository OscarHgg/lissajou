# Level Overhaul: Delete Hand-Crafted Levels, Harder Procedural Floors

**Date:** 2026-03-21
**Status:** Draft

## Overview

Delete all hand-crafted levels (1-7) and the level selection system. The game is now purely roguelike: procedural floors, Floor 0 school showcase, and tuned-up difficulty. Floors are bigger, corridors narrower, enemies faster and more numerous, and new environmental hazards (crumbling tiles, narrow bridges) keep the player under constant pressure.

## Goals

- Every run is procedural — no hand-crafted levels
- The game feels dangerous from Floor 1 onward
- Environmental hazards create urgency (can't just sit still)
- Enemies are a real threat, not decorative
- Floor 0 teaches schools without hand-holding

## Non-Goals

- Breakable walls (Plan 2) — Steel Path in Floor 0 uses a tight zigzag corridor instead, not breakable walls
- Remaining enemy types — Splitter, Warden, Mender, Mimic (Plan 2)
- Biome system (Phase 2+)

---

## 1. Deletions

### Files to Delete
- `lib/levels/level_01.dart`
- `lib/levels/level_02.dart`
- `lib/levels/level_03.dart`
- `lib/levels/level_04.dart`
- `lib/levels/level_05.dart`
- `lib/levels/level_06.dart`
- `lib/levels/level_07.dart`
- `lib/levels/level_loader.dart`
- `lib/ui/level_complete_overlay.dart`

### Files to Gut
- `lib/ui/main_menu.dart` — simplify to single "START RUN" button, remove level grid/progress
- `lib/main.dart` — remove all level-selection flow, keep only roguelike run flow
- `lib/levels/level_data.dart` — remove fields only used by hand-crafted levels (parTimeSeconds, starThresholds, hintText, etc.) if they exist. Keep fields needed by procedural generation.

---

## 2. Procedural Floor Overhaul

### 2.1 Floor Sizing

| Floor | Rooms | Room Size | Corridor Width | Total ~Tiles |
|-------|-------|-----------|----------------|-------------|
| 0 | Special (school showcase) | — | — | ~80 |
| 1 | 4 | 4-5 | 2 | ~60 |
| 2 | 5 | 4-5 | 1-2 | ~75 |
| 3 | 5-6 | 4-6 | 1-2 | ~90 |
| 4 | 6-7 | 5-6 | 1 | ~110 |
| 5+ | 7-8 | 5-6 | 1 | ~130 |

Formula:
```
numRooms = (4 + floor * 0.6).floor().clamp(4, 8)
roomW = 4 + rng.nextInt(floor >= 3 ? 3 : 2)  // 4-5 early, 4-6 late
roomH = 4 + rng.nextInt(floor >= 3 ? 3 : 2)
corridorWidth = floor >= 2 ? 1 : 2  // narrow from floor 2
```

### 2.2 Hazard Holes in Rooms

Random holes punched in rooms to create navigation challenges:
```
holesPerRoom = floor >= 2 ? rng.nextInt(2) + 1 : 0  // 1-2 holes per room from floor 2
```

Holes are placed avoiding:
- Marble spawn tile (start room)
- Descent hole tile (end room / mid rooms)
- 1-tile border from room edges (so they're not invisible)

### 2.3 Narrow Bridges

Between rooms, some corridors are only 1-tile wide over void. On floors 3+, at least one corridor per floor is a narrow bridge (no walls on either side). Falling off the side of a bridge means falling into the void — same death mechanic as falling off any unwalled edge.

### 2.4 Height Variation

More aggressive height changes between rooms:
```
heightOptions = [0.0, 0.5, 1.0, 1.5]  // added 1.5 tier
```

Adjacent rooms must differ by at least 0.5. Ramp corridors create speed — the marble accelerates downhill, making it easy to overshoot into a hole or off an edge.

### 2.5 Crumbling Tiles

New tile type: `CrumblingTile`. When the marble rolls over it:
1. Tile starts cracking (visual: color shifts to reddish, subtle shake)
2. After 1.5s, tile falls away (becomes void)
3. Cannot be restored (permanent for that floor)

Placement:
- Floor 1: 0 crumbling tiles
- Floor 2: 3-5 crumbling tiles scattered in corridors
- Floor 3+: 5-10 crumbling tiles, some in rooms too
- Never placed on marble spawn or descent hole tiles
- Placed preferentially in corridors and room edges (maximizes danger)

Visual: slightly different color from normal tiles (subtle amber tint so player learns to recognize them). Once triggered, red crack lines appear, tile shakes, then falls with a brief animation.

Implementation: `CrumblingTile` extends the visual floor tile concept. Needs:
- `isCrumbling` flag
- `crumbleTimer` (starts at 1.5s when triggered)
- On timer expiry: remove from tile set, remove visual, create void at that position
- Marble detection: check grid position each frame, trigger when marble is on tile

---

## 3. Floor 0: School Showcase

Hand-crafted layout (not procedural). Central platform with 4 branching paths:

### Layout

Central platform: 5x5 tiles at gz=0.

**Wave Path** (north): 12 tiles. The wave field is activated on these tiles (hardcoded for Floor 0 regardless of relics). The marble's weight creates ripples as it rolls, and the `slopeForce` from the wave field pushes it sideways. The player must navigate against the wave current to reach the descent hole. This uses the existing `WaveField.press()` + `slopeForce()` system — no new physics needed.
- Straight corridor, 2 tiles wide, 6 tiles long
- `WaveField` initialized for these tiles with higher spring stiffness (k=120) to make ripples more aggressive
- Random excitation pulses every 0.5s to keep the field active and unpredictable
- Descent hole at the end
- Starter relic: Ripple Shield

**Steel Path** (east): 15 tiles. The Gauntlet — a tight zigzag corridor with walls on both sides. Teaches wall-bouncing and momentum control through tight turns.
- Z-shaped corridor, 1-2 tiles wide, walls on both sides
- Requires precise tilt control through turns
- Descent hole at the end
- Starter relic: Kinetic Harvest

**Ghost Path** (south): 18 tiles. Maze with dead ends. Wrong turns loop back (corridor leads back to a fork). Only one correct route through.
- 3 forks, 2 are dead ends that loop back
- Teaches patience and careful navigation
- Descent hole at the end
- Starter relic: Slippery Surface

**Nature Path** (west): 14 tiles. Platforms connected by narrow 1-tile bridges over void. The bridges have no walls — one wrong tilt and you fall. Teaches terrain awareness and careful navigation near edges.
- 3 small platforms (3x3 each) connected by single-tile bridges (1 tile wide, 1 tile long)
- Height variation between platforms (gz 0 → 0.5 → 0) creates subtle ramp transitions
- The narrow bridges use existing tile/void mechanics — no new physics needed
- Descent hole on the last platform
- Starter relic: Vine Bridge

### Floor 0 Rules
- No enemies
- No time pressure
- Player can explore all 4 paths before committing
- Falling through any path's descent hole grants that school's starter relic

---

## 4. Enemy & Encounter Tuning

### 4.1 AI Aggression

| Enemy | Old Speed Cap | New Speed Cap | Old Force | New Force | Notes |
|-------|--------------|---------------|-----------|-----------|-------|
| Sentinel | 6.0 | 8.5 | 3.5 | 6.0 | Direct pursuit, relentless |
| Specter | 9.0 | 11.0 | 4.5 impulse | 6.5 impulse | Marble bias 30%→50% |
| Orbiter | 7.0 | 8.0 | 4.0 | 5.0 | Orbit radius 6.0→4.5, tighten every 3s |
| Anchor | 3.0 | 4.0 | 2.0 | 3.5 | Density 5.0→8.0 (even harder to push) |

### 4.2 Encounter Scaling (Revised)

| Floor | Enemy Count | Types Available | Arena Size |
|-------|-------------|-----------------|------------|
| 0 | 0 | — | — (school showcase) |
| 1 | 2 | Sentinel, Specter | 12×10 |
| 2 | 3 | + Orbiter | 13×10 |
| 3 | 3-4 | + Anchor | 14×11 |
| 4 | 4-5 | All | 15×11 |
| 5+ | 5-6 | All | 16×12 |

Formula:
```
enemyCount = (2 + floor * 0.7).floor().clamp(2, 6)
arenaW = (12 + floor * 0.8).floor().clamp(12, 16)
arenaH = (10 + floor * 0.4).floor().clamp(10, 12)
```

### 4.3 Arena Hazards

Obstacle holes in arenas scale more aggressively:
```
numObstacles = (2 + floor * 0.6).floor().clamp(2, 5)
```
These are 2x2 void patches that force routing around them. The exit is placed at the opposite corner from entry on floors 3+.

---

## 5. Main Menu Simplification

The main menu becomes a single screen:

```
LISSAJOU
[marble animation]

[ START RUN ]

Best: Floor X
Runs: N
```

- Single button: START RUN
- Stats: best floor reached, total runs (SharedPreferences)
- No level grid, no stars, no per-level progress
- Clean, minimal, gets the player into the action fast

---

## 6. Data Model Changes

### 6.1 CrumblingTile

```dart
class CrumblingTile {
  final int gx;
  final int gy;
  final double gz;
  bool triggered = false;
  double timer = 1.5;
  bool fallen = false;
}
```

Visual rendering: extends FloorTile visuals with:
- Default: subtle amber tint
- Triggered: red crack lines, position jitter
- Fallen: tile removed from render list, void beneath

### 6.2 Floor 0 Data

Floor 0 is a special case in `maze_generator.dart`. It returns a hand-crafted `RogueFloorResult` with 4 descent holes (one at the end of each school path). The central platform is the spawn point, not a hole.

Add to DescentHole:
```dart
RelicSchool? starterSchool; // non-null only for Floor 0 school showcase holes
```

When marble falls through a Floor 0 hole, the `starterSchool` determines which relic is granted (the first relic from that school's pool — Ripple Shield, Kinetic Harvest, Slippery Surface, or Vine Bridge).

---

## 7. Testing Strategy

- **Unit tests**: crumbling tile timer logic, Floor 0 layout validation (4 paths, 4 descent holes), enemy parameter values
- **Smoke test**: game launches, start run works
- **Manual playtest**: Floor 0 all 4 paths, Floor 1-3 difficulty feels threatening, crumbling tiles work
