# Relic Schools Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the relic school system, synergy manager, descent-only progression, relic selection UI, tap abilities, and 2 new enemy types so the roguelike loop is playable with the new design.

**Architecture:** Relic data model gains a `school` field. A `SynergyManager` tracks school counts and activates passive/active synergies. The maze generator drops goal tiles in favor of descent-only progression. After each floor, `RelicSelectOverlay` (already exists, currently unused) presents pick-1-of-3 with school-weighted offering. Tap activates 3-sync abilities with an 8s cooldown shown on the HUD. Two new enemy types (Orbiter, Anchor) demonstrate the expanded roster.

**Tech Stack:** Flutter, Flame 1.18, flame_forge2d 0.18, Dart

**Spec:** `docs/superpowers/specs/2026-03-21-roguelike-relic-system-design.md`

**Scope:** This is Plan 1 of 2. Plan 2 covers remaining enemies (Splitter, Warden, Mender, Mimic), all individual relic effects, Floor 0 school showcase, and breakable walls.

---

## File Map

### New Files
| File | Responsibility |
|------|---------------|
| `lib/roguelike/relic_school.dart` | `RelicSchool` enum, school metadata (name, color, synergy descriptions) |
| `lib/roguelike/synergy_manager.dart` | `SynergyManager` class — school counting, 2-sync/3-sync detection, cooldown timer, passive effect dispatch |
| `lib/roguelike/relic_effects.dart` | `RelicEffectSystem` — per-frame passive relic effects (standalone + 2-sync) |
| `lib/roguelike/relic_offering.dart` | `buildRelicOffer()` — school-weighted relic selection logic |
| `test/roguelike/synergy_manager_test.dart` | Unit tests for SynergyManager |
| `test/roguelike/relic_offering_test.dart` | Unit tests for relic offering weights |
| `test/roguelike/relic_effects_test.dart` | Unit tests for relic effect application |

### Modified Files
| File | Changes |
|------|---------|
| `lib/roguelike/relic.dart` | Add `school` field, expand `RelicType` enum to 25 types, expand `relicPool` |
| `lib/roguelike/run_state.dart` | Integrate `SynergyManager`, update `buildRelicOffer()` to use new offering logic |
| `lib/roguelike/maze_generator.dart` | Remove `goalPosition` from roguelike floors, update `_generateFloor0` |
| `lib/roguelike/encounter_data.dart` | Add `orbiter` and `anchor` to `EnemyType`, add `DescentHole` updates |
| `lib/roguelike/encounter_generator.dart` | Spawn Orbiter/Anchor on higher floors |
| `lib/game/lissajous_game.dart` | Remove resonance meter, conditional wave field, descent-only flow, tap→3-sync, wire synergy manager |
| `lib/game/components/enemy_body.dart` | Add Orbiter and Anchor AI + renderers |
| `lib/main.dart` | Wire `RelicSelectOverlay` after floor completion, update flow |
| `lib/ui/relic_select_overlay.dart` | Add school color/icon, update card design |
| `lib/ui/hud_overlay.dart` | Remove resonance UI, add cooldown ring + school indicator |

### Deleted Files
| File | Reason |
|------|--------|
| `lib/game/resonance_meter.dart` | DOA mechanic, spec says delete |

---

## Task 1: Relic Data Model Refactor

**Files:**
- Create: `lib/roguelike/relic_school.dart`
- Modify: `lib/roguelike/relic.dart`
- Test: `test/roguelike/relic_school_test.dart`

- [ ] **Step 1: Create `relic_school.dart` with school enum and metadata**

```dart
// lib/roguelike/relic_school.dart
import 'package:flutter/painting.dart';

enum RelicSchool { wave, steel, ghost, nature, legendary }

class SchoolMeta {
  final String name;
  final Color color;
  final String twoSyncDesc;
  final String threeSyncDesc;

  const SchoolMeta({
    required this.name,
    required this.color,
    required this.twoSyncDesc,
    required this.threeSyncDesc,
  });
}

const Map<RelicSchool, SchoolMeta> schoolMeta = {
  RelicSchool.wave: SchoolMeta(
    name: 'Wave',
    color: Color(0xFF6688FF),
    twoSyncDesc: 'Wave ripples push nearby enemies',
    threeSyncDesc: 'Tap: shockwave stuns all enemies 2s',
  ),
  RelicSchool.steel: SchoolMeta(
    name: 'Steel',
    color: Color(0xFFCC6644),
    twoSyncDesc: 'Wall bounces damage nearby enemies',
    threeSyncDesc: 'Tap: charge attack — marble becomes projectile 2s',
  ),
  RelicSchool.ghost: SchoolMeta(
    name: 'Ghost',
    color: Color(0xFF44CC66),
    twoSyncDesc: 'After hit, enemies lose tracking 1.5s',
    threeSyncDesc: 'Tap: phase through walls & enemies 3s',
  ),
  RelicSchool.nature: SchoolMeta(
    name: 'Nature',
    color: Color(0xFFCCCC44),
    twoSyncDesc: 'Tiles you cross slow enemies 2s',
    threeSyncDesc: 'Tap: grow vine walls blocking enemies 5s',
  ),
  RelicSchool.legendary: SchoolMeta(
    name: 'Legendary',
    color: Color(0xFFDD88FF),
    twoSyncDesc: '',
    threeSyncDesc: '',
  ),
};
```

- [ ] **Step 2: Expand `RelicType` enum and `relicPool` in `relic.dart`**

Update `lib/roguelike/relic.dart`:
- Expand `RelicType` enum to include all 22 school relics + 3 legendaries
- Add `school` field to `Relic` class
- Replace `relicPool` with full catalog from spec section 2
- Remove `steelMarble` type (replaced by Steel 3-sync)
- Update `pickRelicOffer` signature (will be replaced in Task 5, but keep it compiling)

New `RelicType` enum values:
```dart
enum RelicType {
  // Wave
  harmonicPulse, rippleShield, resonantSkin, frequencyLock, echoChamber,
  // Steel
  denseCore, batteringRam, ironCladding, kineticHarvest, magnetism, ricochet,
  // Ghost
  ghostMarble, afterimage, fade, slipperySurface, soulLink,
  // Nature
  groovedShell, rootGrip, tileChisel, vineBridge, brambleTrail, sporeCloud,
  // Legendary
  splitMarble, giantMarble, voidMarble,
}
```

Updated `Relic` class:
```dart
class Relic {
  final RelicType type;
  final String name;
  final String description;
  final RelicSchool school;

  const Relic(this.type, this.name, this.description, this.school);
}
```

- [ ] **Step 3: Write a basic test that the relic pool covers all schools**

```dart
// test/roguelike/relic_school_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lissajou/roguelike/relic.dart';
import 'package:lissajou/roguelike/relic_school.dart';

void main() {
  test('every non-legendary school has at least 5 relics', () {
    for (final school in [RelicSchool.wave, RelicSchool.steel, RelicSchool.ghost, RelicSchool.nature]) {
      final count = relicPool.where((r) => r.school == school).length;
      expect(count, greaterThanOrEqualTo(5), reason: '${school.name} has $count relics');
    }
  });

  test('legendary school has exactly 3 relics', () {
    expect(relicPool.where((r) => r.school == RelicSchool.legendary).length, 3);
  });

  test('every RelicType has exactly one entry in relicPool', () {
    for (final type in RelicType.values) {
      expect(relicPool.where((r) => r.type == type).length, 1, reason: '${type.name}');
    }
  });
}
```

- [ ] **Step 4: Run tests**

Run: `flutter test test/roguelike/relic_school_test.dart`
Expected: PASS (3 tests)

- [ ] **Step 5: Fix compile errors across codebase**

The old `RelicType` values (`heavy`, `grip`, `ghost`, `bouncer`) are renamed. Update all references in:
- `lib/game/lissajous_game.dart` — `_hasRelic()` calls: `heavy`→`denseCore`, `grip`→`groovedShell`, `ghost`→`ghostMarble`, `bouncer`→`resonantSkin`
- `lib/roguelike/run_state.dart` — `buildRelicOffer()` still uses old `pickRelicOffer`
- `lib/roguelike/maze_generator.dart` — reward cycle references old types
- `lib/roguelike/encounter_data.dart` — no changes needed yet
- `lib/ui/relic_select_overlay.dart` — uses `Relic` class, add `school` param
- `lib/ui/encounter_result_overlay.dart` — uses `RelicType`, update names

- [ ] **Step 6: Verify full project compiles**

Run: `flutter analyze --no-fatal-infos`
Expected: No errors (infos OK)

- [ ] **Step 7: Commit**

```bash
git add lib/roguelike/relic_school.dart lib/roguelike/relic.dart test/roguelike/relic_school_test.dart
git add -u  # pick up renames across other files
git commit -m "feat: add relic school system with 25-relic catalog"
```

---

## Task 2: Synergy Manager

**Files:**
- Create: `lib/roguelike/synergy_manager.dart`
- Create: `test/roguelike/synergy_manager_test.dart`

- [ ] **Step 1: Write failing tests for SynergyManager**

```dart
// test/roguelike/synergy_manager_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lissajou/roguelike/relic.dart';
import 'package:lissajou/roguelike/relic_school.dart';
import 'package:lissajou/roguelike/synergy_manager.dart';

void main() {
  group('SynergyManager', () {
    test('empty relics — no synergies', () {
      final sm = SynergyManager();
      sm.updateRelics([]);
      expect(sm.hasTwoSync(RelicSchool.wave), false);
      expect(sm.hasThreeSync(RelicSchool.wave), false);
      expect(sm.activeSchool, isNull);
    });

    test('1 wave relic — no synergy', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield]);
      expect(sm.hasTwoSync(RelicSchool.wave), false);
      expect(sm.schoolCount(RelicSchool.wave), 1);
    });

    test('2 wave relics — 2-sync active', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.resonantSkin]);
      expect(sm.hasTwoSync(RelicSchool.wave), true);
      expect(sm.hasThreeSync(RelicSchool.wave), false);
    });

    test('3 wave relics — both synergies active', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.resonantSkin, RelicType.echoChamber]);
      expect(sm.hasTwoSync(RelicSchool.wave), true);
      expect(sm.hasThreeSync(RelicSchool.wave), true);
      expect(sm.activeSchool, RelicSchool.wave);
    });

    test('mixed schools — no synergies', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.denseCore, RelicType.ghostMarble]);
      expect(sm.hasTwoSync(RelicSchool.wave), false);
      expect(sm.hasTwoSync(RelicSchool.steel), false);
      expect(sm.hasTwoSync(RelicSchool.ghost), false);
    });

    test('cooldown starts ready', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.resonantSkin, RelicType.echoChamber]);
      expect(sm.canActivate, true);
    });

    test('activation triggers cooldown', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.resonantSkin, RelicType.echoChamber]);
      final activated = sm.tryActivate();
      expect(activated, true);
      expect(sm.canActivate, false);
      expect(sm.cooldownFraction, closeTo(1.0, 0.01));
    });

    test('cooldown recovers over time', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.resonantSkin, RelicType.echoChamber]);
      sm.tryActivate();
      sm.update(4.0); // half of 8s cooldown
      expect(sm.cooldownFraction, closeTo(0.5, 0.01));
      sm.update(4.0); // full cooldown
      expect(sm.canActivate, true);
    });

    test('tryActivate returns false without 3-sync', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.rippleShield, RelicType.resonantSkin]);
      expect(sm.tryActivate(), false);
    });

    test('legendary relics do not count toward school synergies', () {
      final sm = SynergyManager();
      sm.updateRelics([RelicType.splitMarble, RelicType.rippleShield]);
      expect(sm.hasTwoSync(RelicSchool.wave), false);
      expect(sm.hasTwoSync(RelicSchool.legendary), false); // legendaries never sync
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/roguelike/synergy_manager_test.dart`
Expected: FAIL (SynergyManager not found)

- [ ] **Step 3: Implement SynergyManager**

```dart
// lib/roguelike/synergy_manager.dart
import 'relic.dart';
import 'relic_school.dart';

class SynergyManager {
  static const double cooldownDuration = 8.0;

  final Map<RelicSchool, int> _counts = {};
  double _cooldownRemaining = 0.0;

  /// The school with 3+ relics (for active ability), or null.
  RelicSchool? get activeSchool {
    for (final school in [RelicSchool.wave, RelicSchool.steel, RelicSchool.ghost, RelicSchool.nature]) {
      if (hasThreeSync(school)) return school;
    }
    return null;
  }

  int schoolCount(RelicSchool school) => _counts[school] ?? 0;
  bool hasTwoSync(RelicSchool school) => schoolCount(school) >= 2;
  bool hasThreeSync(RelicSchool school) => schoolCount(school) >= 3;

  bool get canActivate => activeSchool != null && _cooldownRemaining <= 0;
  double get cooldownFraction =>
      activeSchool == null ? 0.0 : (_cooldownRemaining / cooldownDuration).clamp(0.0, 1.0);

  void updateRelics(List<RelicType> relics) {
    _counts.clear();
    for (final type in relics) {
      final relic = relicFor(type);
      if (relic.school == RelicSchool.legendary) continue;
      _counts[relic.school] = (_counts[relic.school] ?? 0) + 1;
    }
  }

  bool tryActivate() {
    if (!canActivate) return false;
    _cooldownRemaining = cooldownDuration;
    return true;
  }

  void update(double dt) {
    if (_cooldownRemaining > 0) {
      _cooldownRemaining = (_cooldownRemaining - dt).clamp(0.0, cooldownDuration);
    }
  }

  void reset() {
    _counts.clear();
    _cooldownRemaining = 0.0;
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/roguelike/synergy_manager_test.dart`
Expected: PASS (all 9 tests)

- [ ] **Step 5: Commit**

```bash
git add lib/roguelike/synergy_manager.dart test/roguelike/synergy_manager_test.dart
git commit -m "feat: add SynergyManager with school counting and cooldown"
```

---

## Task 3: Delete ResonanceMeter & Clean Up

**Files:**
- Delete: `lib/game/resonance_meter.dart`
- Modify: `lib/game/lissajous_game.dart` — remove all resonance references
- Modify: `lib/ui/hud_overlay.dart` — remove resonance UI

- [ ] **Step 1: Delete `resonance_meter.dart`**

```bash
git rm lib/game/resonance_meter.dart
```

- [ ] **Step 2: Remove resonance references from `lissajous_game.dart`**

Search for and remove:
- `import` of `resonance_meter.dart`
- `ResonanceMeter?` field declaration and initialization
- All `resonanceMeter?.` calls (in `update`, `onTapDown`, `_buildLevel`, `restartLevel`)
- Getter properties: `showResonance`, `resonanceCharge`, `resonanceBeatPhase`, `resonanceLastInRhythm`, `resonanceFlashTimer`
- Any resonance-related mode branching in `onTapDown`

Replace the resonance tap mode in `onTapDown` with a no-op for now (Task 7 will add 3-sync tap).

- [ ] **Step 3: Remove resonance UI from `hud_overlay.dart`**

Remove:
- The resonance beat meter `CustomPainter` and its widget
- The green flash overlay for in-rhythm hits
- The "BEAT ×N.N" multiplier text
- References to `game.showResonance`, `game.resonanceCharge`, etc.

- [ ] **Step 4: Verify project compiles and runs**

Run: `flutter analyze --no-fatal-infos`
Expected: No errors

- [ ] **Step 5: Commit**

```bash
git add -u
git commit -m "chore: delete ResonanceMeter (DOA mechanic)"
```

---

## Task 4: Descent-Only Progression

**Files:**
- Modify: `lib/roguelike/maze_generator.dart` — remove goal position from roguelike floors
- Modify: `lib/game/lissajous_game.dart` — remove goal tile in roguelike, detect descent hole as level exit
- Modify: `lib/main.dart` — update flow: descent = advance, no goal-based completion

- [ ] **Step 1: Update `maze_generator.dart`**

In `generateRogueFloor()`:
- Remove `goalGX`, `goalGY` calculation (lines ~58-65 in current code)
- Set `levelData.goalPosition` to `null` (or a sentinel like `Vector2(-999, -999)`)
- Ensure at least 1 descent hole is always generated (even on floor 0)
- Update `_generateFloor0()` to include a descent hole in the end room instead of just a goal

For floor 0 specifically: place the descent hole at the center of the last room (where the goal used to be).

- [ ] **Step 2: Update `lissajous_game.dart` — skip goal tile in roguelike**

In `_buildLevel()`:
- If `levelData.goalPosition` is null/sentinel, skip creating the `GoalTile` and goal physics body
- Descent holes are already built via `_buildDescentHoleTiles()`

In `_tickPlaying()`:
- The goal proximity check (magnetism, goal detection) should be skipped when no goal exists
- Descent hole detection already works (triggers `_enterEncounter` or phase change)

- [ ] **Step 3: Update descent hole behavior — direct descent (no encounter) for floor exit**

Currently ALL descent holes trigger encounters. We need two types:
- **Exit hole**: falling through = advance to next floor (no encounter)
- **Encounter hole**: falling through = encounter arena

In `maze_generator.dart`:
- The last room's descent hole is the **exit hole** (set `encounterSeed = -1` or add an `isExit` field to `DescentHole`)
- Mid-room holes remain encounter holes

In `lissajous_game.dart`:
- When marble falls into a descent hole, check if it's the exit hole
- Exit hole: call `onLevelComplete` (same as old goal behavior — screen fades, next floor)
- Encounter hole: existing `_enterEncounter()` flow

Add `bool isExit` field to `DescentHole` in `encounter_data.dart`:
```dart
class DescentHole {
  final int gx;
  final int gy;
  final int encounterSeed;
  final RelicType? reward; // null for exit holes
  final bool isExit;

  const DescentHole({
    required this.gx,
    required this.gy,
    this.encounterSeed = 0,
    this.reward,
    this.isExit = false,
  });
}
```

- [ ] **Step 4: Update `main.dart` flow**

In `_onLevelComplete()`:
- This is now called when marble falls through the exit descent hole
- Show `RelicSelectOverlay` (wired in Task 5) instead of immediately advancing

- [ ] **Step 5: Verify the roguelike loop works end-to-end**

Run the app, start a roguelike run. Verify:
- Floor 0 has no goal tile, only a descent hole
- Falling into descent hole advances to next floor (marble falls, fades, new floor loads from above)
- Encounter holes still trigger encounters

Run: `flutter analyze --no-fatal-infos`

- [ ] **Step 6: Commit**

```bash
git add -u
git commit -m "feat: descent-only progression — remove goal tiles from roguelike"
```

---

## Task 5: Relic Offering & Selection UI

**Files:**
- Create: `lib/roguelike/relic_offering.dart`
- Create: `test/roguelike/relic_offering_test.dart`
- Modify: `lib/ui/relic_select_overlay.dart` — add school colors/icons
- Modify: `lib/main.dart` — wire overlay after floor completion
- Modify: `lib/roguelike/run_state.dart` — use new offering logic

- [ ] **Step 1: Write failing tests for relic offering**

```dart
// test/roguelike/relic_offering_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lissajou/roguelike/relic.dart';
import 'package:lissajou/roguelike/relic_school.dart';
import 'package:lissajou/roguelike/relic_offering.dart';

void main() {
  test('offers exactly 3 relics when pool is large enough', () {
    final offer = buildRelicOffer(owned: [], seed: 42);
    expect(offer.length, 3);
  });

  test('never offers already-owned relics', () {
    final owned = [RelicType.rippleShield, RelicType.denseCore];
    final offer = buildRelicOffer(owned: owned, seed: 42);
    for (final r in offer) {
      expect(owned.contains(r.type), false);
    }
  });

  test('weighting favors existing schools', () {
    // With 2 wave relics owned, run many seeds and check wave appears more often
    final owned = [RelicType.rippleShield, RelicType.resonantSkin];
    int waveCount = 0;
    for (int seed = 0; seed < 200; seed++) {
      final offer = buildRelicOffer(owned: owned, seed: seed);
      if (offer.any((r) => r.school == RelicSchool.wave)) waveCount++;
    }
    // With weighting, wave should appear in >60% of offers (vs ~20% unweighted for 3 remaining wave relics out of ~20)
    expect(waveCount, greaterThan(100));
  });

  test('does not offer legendary relics in normal offers', () {
    final offer = buildRelicOffer(owned: [], seed: 42);
    expect(offer.any((r) => r.school == RelicSchool.legendary), false);
  });

  test('encounter reward is from a school the player lacks', () {
    final owned = [RelicType.rippleShield, RelicType.resonantSkin]; // wave only
    final reward = pickEncounterReward(owned: owned, seed: 42);
    expect(reward.school, isNot(RelicSchool.wave));
    expect(reward.school, isNot(RelicSchool.legendary));
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/roguelike/relic_offering_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement `relic_offering.dart`**

```dart
// lib/roguelike/relic_offering.dart
import 'dart:math';
import 'relic.dart';
import 'relic_school.dart';

/// Build a pick-1-of-3 relic offer, weighted toward owned schools.
List<Relic> buildRelicOffer({
  required List<RelicType> owned,
  required int seed,
}) {
  final rng = Random(seed);
  final ownedSet = owned.toSet();

  // Count owned schools
  final schoolCounts = <RelicSchool, int>{};
  for (final type in owned) {
    final school = relicFor(type).school;
    if (school != RelicSchool.legendary) {
      schoolCounts[school] = (schoolCounts[school] ?? 0) + 1;
    }
  }

  // Available non-legendary relics not yet owned
  final available = relicPool
      .where((r) => r.school != RelicSchool.legendary && !ownedSet.contains(r.type))
      .toList();
  if (available.isEmpty) return [];

  // Weight: base 1.0 + 0.5 per owned relic in same school
  final weights = available.map((r) {
    final schoolCount = schoolCounts[r.school] ?? 0;
    return 1.0 + schoolCount * 0.5;
  }).toList();

  // Weighted random pick without replacement
  final picked = <Relic>[];
  final indices = List.generate(available.length, (i) => i);
  for (int i = 0; i < 3 && indices.isNotEmpty; i++) {
    final totalWeight = indices.fold(0.0, (sum, idx) => sum + weights[idx]);
    var roll = rng.nextDouble() * totalWeight;
    int chosen = indices.last;
    for (final idx in indices) {
      roll -= weights[idx];
      if (roll <= 0) { chosen = idx; break; }
    }
    picked.add(available[chosen]);
    indices.remove(chosen);
  }

  return picked;
}

/// Pick a relic from a school the player doesn't have yet (for encounter rewards).
Relic pickEncounterReward({
  required List<RelicType> owned,
  required int seed,
}) {
  final rng = Random(seed);
  final ownedSchools = <RelicSchool>{};
  for (final type in owned) {
    ownedSchools.add(relicFor(type).school);
  }

  // Schools the player hasn't touched
  var targetSchools = [RelicSchool.wave, RelicSchool.steel, RelicSchool.ghost, RelicSchool.nature]
      .where((s) => !ownedSchools.contains(s))
      .toList();
  if (targetSchools.isEmpty) {
    targetSchools = [RelicSchool.wave, RelicSchool.steel, RelicSchool.ghost, RelicSchool.nature];
  }

  final candidates = relicPool
      .where((r) => targetSchools.contains(r.school) && !owned.contains(r.type))
      .toList();
  if (candidates.isEmpty) {
    // Fallback: any non-legendary, non-owned relic
    final fallback = relicPool
        .where((r) => r.school != RelicSchool.legendary && !owned.contains(r.type))
        .toList();
    return fallback[rng.nextInt(fallback.length)];
  }

  return candidates[rng.nextInt(candidates.length)];
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/roguelike/relic_offering_test.dart`
Expected: PASS

- [ ] **Step 5: Update `relic_select_overlay.dart` with school colors**

Modify the `_RelicCard` widget:
- Replace the generic cyan `Icons.auto_awesome` with the school's color from `schoolMeta[relic.school]`
- Show school name label (e.g., "WAVE" in blue) above the relic name
- Highlight the card border with school color

- [ ] **Step 6: Wire `RelicSelectOverlay` in `main.dart`**

In `_onLevelComplete()`:
- Generate offer via `buildRelicOffer(owned: _runState!.relics, seed: _runState!.floorSeed)`
- Set state to show `RelicSelectOverlay` with the offer
- On selection: `_runState!.collectRelic(selectedType)`, update game relics, advance floor

Add state:
```dart
List<Relic>? _pendingRelicOffer;
bool _showRelicSelect = false;
```

In `build()`:
```dart
if (_showRelicSelect && _pendingRelicOffer != null)
  RelicSelectOverlay(
    offers: _pendingRelicOffer!,
    onSelected: _onRelicSelected,
  ),
```

- [ ] **Step 7: Update `run_state.dart`**

Remove old `buildRelicOffer()` method (it used the old `pickRelicOffer`). The offering logic now lives in `relic_offering.dart` and is called from `main.dart`.

- [ ] **Step 8: Update `maze_generator.dart` reward cycle**

Update the descent hole reward cycle to use `pickEncounterReward()` instead of the hardcoded cycle. Pass `owned: runState.relics` and `seed: hole-specific seed`.

This requires `maze_generator.dart` to accept the current relic list, or the reward is determined at encounter-entry time in `main.dart` instead of at generation time. **Simpler approach**: determine the encounter reward when the marble falls in (in `_onEncounterCleared` or `_enterEncounter`), not at maze generation time. Update `DescentHole` to make `reward` nullable for encounter holes.

- [ ] **Step 9: Verify full flow**

Run app → start run → complete floor 0 → relic select overlay appears → pick a relic → floor 1 loads. Verify:
- 3 relics shown with school colors
- Picking one adds it to run state
- Next floor generates correctly

- [ ] **Step 10: Commit**

```bash
git add lib/roguelike/relic_offering.dart test/roguelike/relic_offering_test.dart
git add -u
git commit -m "feat: school-weighted relic offering with pick-1-of-3 UI"
```

---

## Task 6: Wire SynergyManager into Game

**Files:**
- Modify: `lib/game/lissajous_game.dart` — add SynergyManager, conditional WaveField
- Modify: `lib/main.dart` — pass synergy state updates

- [ ] **Step 1: Add SynergyManager to `LissajousGame`**

In `lissajous_game.dart`:
```dart
import '../roguelike/synergy_manager.dart';

// Add field:
final SynergyManager synergy = SynergyManager();
```

- [ ] **Step 2: Update `initRun()` and `updateRelics()` to sync SynergyManager**

```dart
void initRun(List<RelicType> relics) {
  activeRelics = List.of(relics);
  synergy.updateRelics(relics);
  // ... existing code
}

void updateRelics(List<RelicType> relics) {
  activeRelics = List.of(relics);
  synergy.updateRelics(relics);
  // ... existing code
}
```

- [ ] **Step 3: Call `synergy.update(dt)` in the game update loop**

In the main `update(double dt)` method, add:
```dart
synergy.update(dt);
```

- [ ] **Step 4: Make WaveField conditional on Wave school relics**

In `_buildLevel()`, change wave field creation:
```dart
// Only create wave field if player has Wave school relics
if (synergy.schoolCount(RelicSchool.wave) > 0) {
  waveField = WaveField(tileKeys, k: data.waveK ?? 80.0, damp: data.waveDamp ?? 1.8);
} else {
  waveField = null;
}
```

Guard all `waveField?.` calls (they're already null-safe since it's `WaveField?`).

- [ ] **Step 5: Expose synergy getters for HUD**

Add to `LissajousGame`:
```dart
bool get hasActiveAbility => synergy.activeSchool != null;
RelicSchool? get activeAbilitySchool => synergy.activeSchool;
double get abilityCooldownFraction => synergy.cooldownFraction;
bool get canActivateAbility => synergy.canActivate;
```

- [ ] **Step 6: Verify project compiles**

Run: `flutter analyze --no-fatal-infos`

- [ ] **Step 7: Commit**

```bash
git add -u
git commit -m "feat: wire SynergyManager into game loop with conditional WaveField"
```

---

## Task 7: Tap Mechanic — 3-Sync Active Abilities

**Files:**
- Modify: `lib/game/lissajous_game.dart` — tap handler triggers 3-sync
- Test: manual playtesting (active abilities are physics/visual effects)

- [ ] **Step 1: Implement 3-sync tap handler in `onTapDown`**

Replace the old resonance/interference tap logic with:

```dart
@override
void onTapDown(TapDownEvent event) {
  if (phase != GamePhase.playing && phase != GamePhase.encounter) return;

  // 3-sync ability activation
  if (synergy.tryActivate()) {
    final school = synergy.activeSchool!;
    switch (school) {
      case RelicSchool.wave:
        _activateWaveShockwave();
      case RelicSchool.steel:
        _activateSteelCharge();
      case RelicSchool.ghost:
        _activateGhostPhase();
      case RelicSchool.nature:
        _activateNatureVines();
      case RelicSchool.legendary:
        break; // legendaries have no tap ability
    }
    return;
  }

  // Tile Chisel tap (if relic owned and in encounter)
  if (_hasRelic(RelicType.tileChisel) && phase == GamePhase.encounter) {
    _handleTileChiselTap(event);
  }
}
```

- [ ] **Step 2: Implement placeholder ability methods**

Each ability method applies an immediate effect. Start with simple implementations that can be refined:

```dart
// Active ability duration tracking
double _abilityTimer = 0.0;
RelicSchool? _activeAbilityEffect;

void _activateWaveShockwave() {
  // Push all enemies away from marble with strong impulse
  final mPos = marble?.body.position;
  if (mPos == null) return;
  for (final enemy in _enemyBodies) {
    if (!enemy.isAlive) continue;
    final diff = enemy.worldPosition - mPos;
    final dist = diff.length;
    if (dist > 0.1 && dist < 20.0) {
      enemy.body.applyLinearImpulse(diff.normalized() * (25.0 / (1 + dist * 0.2)));
    }
  }
  // Stun enemies for 2s
  _abilityTimer = 2.0;
  _activeAbilityEffect = RelicSchool.wave;
}

void _activateSteelCharge() {
  // Marble becomes a high-speed projectile in its current direction for 2s
  final vel = marble?.body.linearVelocity;
  if (vel == null || vel.length < 0.1) return;
  marble!.body.linearVelocity = vel.normalized() * 20.0;
  _abilityTimer = 2.0;
  _activeAbilityEffect = RelicSchool.steel;
}

void _activateGhostPhase() {
  // Marble phases through walls and enemies for 3s
  // Disable collision fixtures
  _abilityTimer = 3.0;
  _activeAbilityEffect = RelicSchool.ghost;
  _setMarbleCollision(false);
}

void _activateNatureVines() {
  // Block tiles around enemies for 5s
  // Simplified: increase enemy linear damping dramatically for 5s
  _abilityTimer = 5.0;
  _activeAbilityEffect = RelicSchool.nature;
  for (final enemy in _enemyBodies) {
    if (enemy.isAlive) {
      enemy.body.linearDamping = 10.0; // very high damping = stuck
    }
  }
}
```

- [ ] **Step 3: Tick ability timers in update loop**

```dart
// In update(double dt), after synergy.update(dt):
if (_abilityTimer > 0) {
  _abilityTimer -= dt;
  if (_abilityTimer <= 0) {
    _deactivateAbilityEffect();
  }
}
```

```dart
void _deactivateAbilityEffect() {
  switch (_activeAbilityEffect) {
    case RelicSchool.ghost:
      _setMarbleCollision(true);
    case RelicSchool.nature:
      for (final enemy in _enemyBodies) {
        enemy.body.linearDamping = enemy.enemyType == EnemyType.sentinel ? 1.5 : 0.8;
      }
    default:
      break;
  }
  _activeAbilityEffect = null;
}
```

- [ ] **Step 4: Add `_setMarbleCollision` helper**

```dart
void _setMarbleCollision(bool enabled) {
  final body = marble?.body;
  if (body == null) return;
  for (final fixture in body.fixtures) {
    fixture.isSensor = !enabled; // sensor = no collision response
  }
}
```

- [ ] **Step 5: Expose ability state for HUD**

```dart
bool get isAbilityActive => _activeAbilityEffect != null;
RelicSchool? get activeAbilityEffect => _activeAbilityEffect;
```

- [ ] **Step 6: Verify — assign 3 wave relics via debug, tap triggers shockwave**

Temporarily hardcode 3 wave relics in `initRun()` to test. Verify:
- Tap causes visible enemy knockback
- Enemies are stunned (don't move) for ~2s
- Cooldown prevents re-tap for 8s
- Remove debug hardcode after testing

- [ ] **Step 7: Commit**

```bash
git add -u
git commit -m "feat: tap activates 3-sync abilities (wave/steel/ghost/nature)"
```

---

## Task 8: HUD — Cooldown Ring & School Indicator

**Files:**
- Modify: `lib/ui/hud_overlay.dart` — add cooldown ring, school pills, remove old UI

- [ ] **Step 1: Add school indicator pills (top-left, below home button)**

Show collected relics grouped by school as colored pills:
```dart
Widget _buildSchoolIndicator(LissajousGame game) {
  final relics = game.activeRelics;
  if (relics.isEmpty) return const SizedBox.shrink();

  // Group by school
  final groups = <RelicSchool, int>{};
  for (final type in relics) {
    final school = relicFor(type).school;
    groups[school] = (groups[school] ?? 0) + 1;
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: groups.entries.map((e) {
      final meta = schoolMeta[e.key]!;
      final has2 = e.value >= 2;
      final has3 = e.value >= 3;
      return Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: meta.color.withOpacity(0.2),
          border: Border.all(color: meta.color.withOpacity(has2 ? 0.8 : 0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '${meta.name.toUpperCase()} ×${e.value}${has3 ? " ⚡" : has2 ? " +" : ""}',
          style: TextStyle(color: meta.color, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      );
    }).toList(),
  );
}
```

- [ ] **Step 2: Add cooldown ring (bottom-center, replaces restart button position)**

When player has a 3-sync ability, show a circular cooldown indicator:
```dart
Widget _buildCooldownRing(LissajousGame game) {
  if (!game.hasActiveAbility) return const SizedBox.shrink();

  final school = game.activeAbilitySchool!;
  final meta = schoolMeta[school]!;
  final fraction = game.abilityCooldownFraction;
  final ready = game.canActivateAbility;

  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 56,
        height: 56,
        child: CustomPaint(
          painter: _CooldownRingPainter(
            fraction: fraction,
            color: meta.color,
            ready: ready,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        ready ? 'TAP' : '',
        style: TextStyle(color: meta.color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    ],
  );
}
```

- [ ] **Step 3: Implement `_CooldownRingPainter`**

```dart
class _CooldownRingPainter extends CustomPainter {
  final double fraction; // 1.0 = full cooldown, 0.0 = ready
  final Color color;
  final bool ready;

  _CooldownRingPainter({required this.fraction, required this.color, required this.ready});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;

    // Background ring
    canvas.drawCircle(center, radius, Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);

    // Progress arc (fills as cooldown recovers)
    final sweepAngle = (1.0 - fraction) * 2 * 3.14159;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2, // start from top
      sweepAngle,
      false,
      Paint()
        ..color = ready ? color : color.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // Center icon when ready
    if (ready) {
      canvas.drawCircle(center, 6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _CooldownRingPainter old) =>
      old.fraction != fraction || old.ready != ready;
}
```

- [ ] **Step 4: Remove old interference charge UI**

Remove the interference pulse indicator (A/B charges) from the HUD since that mode is being replaced.

- [ ] **Step 5: Verify HUD displays correctly**

Run the app, start a run, collect 2+ relics from a school. Verify:
- School pills show with correct colors and counts
- "+" appears at 2-sync
- "⚡" appears at 3-sync
- Cooldown ring appears when 3-sync is active
- Ring fills after tapping, shows "TAP" when ready

- [ ] **Step 6: Commit**

```bash
git add -u
git commit -m "feat: HUD school indicators and ability cooldown ring"
```

---

## Task 9: Two New Enemy Types — Orbiter & Anchor

**Files:**
- Modify: `lib/roguelike/encounter_data.dart` — add `orbiter`, `anchor` to `EnemyType`
- Modify: `lib/game/components/enemy_body.dart` — add AI + renderers
- Modify: `lib/roguelike/encounter_generator.dart` — spawn new types on higher floors

- [ ] **Step 1: Add new types to `EnemyType` enum**

In `encounter_data.dart`:
```dart
enum EnemyType { sentinel, specter, orbiter, anchor }
```

- [ ] **Step 2: Implement Orbiter AI in `enemy_body.dart`**

Add to the `EnemyAI.update()` switch:
```dart
case EnemyType.orbiter:
  _nextTick = 0.05; // fast updates for smooth orbiting
  final toMarble = marbleWorldPos - _body.worldPosition;
  final dist = toMarble.length;
  final targetRadius = 6.0; // ~3 grid tiles

  // Orbit: perpendicular force + radial correction
  if (dist > 0.1) {
    // Perpendicular (tangent) direction for circling
    final tangent = Vector2(-toMarble.y, toMarble.x).normalized();
    // Radial correction to maintain distance
    final radial = toMarble.normalized() * (dist - targetRadius) * 0.5;
    _body.body.applyForce(tangent * 4.0 + radial);
  }

  // Tighten every 4s for 1s
  _timer += dt;
  // (tightening handled by modulating targetRadius based on timer)

  final vel = _body.body.linearVelocity;
  if (vel.length > 7.0) {
    _body.body.linearVelocity = vel.normalized() * 7.0;
  }
```

- [ ] **Step 3: Implement Anchor AI in `enemy_body.dart`**

```dart
case EnemyType.anchor:
  _nextTick = 0.1;
  // Move toward a target position (set to exit/descent hole position)
  final target = _anchorTarget ?? marbleWorldPos; // fallback to marble
  final diff = target - _body.worldPosition;
  final dist = diff.length;
  if (dist > 0.5) {
    _body.body.applyForce(diff.normalized() * 2.0);
  }
  // Very slow, very heavy
  final vel = _body.body.linearVelocity;
  if (vel.length > 3.0) {
    _body.body.linearVelocity = vel.normalized() * 3.0;
  }
```

Update `EnemyBody.createBody()` to set higher mass for Anchor:
```dart
final fixtureDef = FixtureDef(shape)
  ..density = enemyType == EnemyType.anchor ? 5.0 : 1.0
  ..friction = 0.2
  ..restitution = 0.1;
```

Update `EnemyBody.createBody()` linearDamping per type:
```dart
..linearDamping = switch (enemyType) {
  EnemyType.sentinel => 1.5,
  EnemyType.specter => 0.8,
  EnemyType.orbiter => 0.6,
  EnemyType.anchor => 3.0,
}
```

- [ ] **Step 4: Add Orbiter and Anchor renderers in `enemy_body.dart`**

Extend `EnemyRenderer.renderIso()`:

**Orbiter (yellow):**
```dart
case EnemyType.orbiter:
  canvas.drawCircle(
    Offset(cx, cy),
    r,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        radius: 0.9,
        colors: [Color(0xFFFFDD44), Color(0xFFCC9900), Color(0xFF665500)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(rect),
  );
```

**Anchor (blue, larger):**
```dart
case EnemyType.anchor:
  // Slightly larger than normal enemies
  final ar = r * 1.3;
  final aRect = Rect.fromCircle(center: Offset(cx, cy), radius: ar);
  canvas.drawCircle(
    Offset(cx, cy),
    ar,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        radius: 0.9,
        colors: [Color(0xFF44DDFF), Color(0xFF2288AA), Color(0xFF114455)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(aRect),
  );
```

- [ ] **Step 5: Update encounter generator to spawn new types**

In `encounter_generator.dart`, update enemy type selection:
```dart
EnemyType _pickEnemyType(Random rng, int floor) {
  if (floor >= 3) {
    // Tier 2 available
    final types = [EnemyType.sentinel, EnemyType.specter, EnemyType.orbiter, EnemyType.anchor];
    return types[rng.nextInt(types.length)];
  }
  // Tier 1 only
  return rng.nextBool() ? EnemyType.sentinel : EnemyType.specter;
}
```

Replace the hardcoded `rng.nextBool() ? EnemyType.sentinel : EnemyType.specter` with `_pickEnemyType(rng, floor)`.

- [ ] **Step 6: Pass `floor` to `generateEncounter()`**

Update signature:
```dart
EncounterData generateEncounter(int floor, int seed, RelicType reward)
```
This already takes `floor` as the first parameter — just use it in `_pickEnemyType`.

- [ ] **Step 7: Set Anchor target to exit position**

The Anchor needs to know where the exit/descent hole is so it can park there. Pass `exitPosition` from `EncounterData` to the AI. Add a `Vector2? anchorTarget` field to `EnemyAI` and set it when the encounter loads.

In `lissajous_game.dart` `_enterEncounter()`, when creating enemies:
```dart
final ai = EnemyAI(body, spawn.type);
if (spawn.type == EnemyType.anchor) {
  ai.anchorTarget = encounter.exitPosition;
}
```

- [ ] **Step 8: Verify new enemies appear on floor 3+**

Run the app, play through floors 0-3. On floor 3+ encounters, verify:
- Orbiters circle the marble at ~3 tile distance
- Anchors slowly move toward the exit and are hard to push
- Both render with correct colors
- Both can be knocked off edges

- [ ] **Step 9: Commit**

```bash
git add -u
git commit -m "feat: add Orbiter and Anchor enemy types (Tier 2)"
```

---

## Task 10: Basic 2-Sync Passive Effects

**Files:**
- Modify: `lib/game/lissajous_game.dart` — apply 2-sync effects each frame

- [ ] **Step 1: Implement Wave 2-sync (ripples push enemies)**

In the encounter/playing tick, if `synergy.hasTwoSync(RelicSchool.wave)` and `waveField != null`:
```dart
if (synergy.hasTwoSync(RelicSchool.wave) && waveField != null) {
  for (final enemy in _enemyBodies) {
    if (!enemy.isAlive) continue;
    final force = waveField!.slopeForce(enemy.worldPosition.x, enemy.worldPosition.y);
    if (force.length > 0.1) {
      enemy.body.applyForce(force * 2.0);
    }
  }
}
```

- [ ] **Step 2: Implement Steel 2-sync (wall bounces damage enemies)**

Track wall bounce events. In the marble's contact listener (or by checking velocity reversal), detect wall bounces and damage nearby enemies:

```dart
if (synergy.hasTwoSync(RelicSchool.steel) && _marbleBounced) {
  final mPos = marble!.body.position;
  for (final enemy in _enemyBodies) {
    if (!enemy.isAlive) continue;
    final dist = (enemy.worldPosition - mPos).length;
    if (dist < 4.0) { // ~2 grid tiles
      final pushDir = (enemy.worldPosition - mPos).normalized();
      enemy.body.applyLinearImpulse(pushDir * 5.0);
    }
  }
  _marbleBounced = false;
}
```

Add a `bool _marbleBounced = false` flag, set to `true` in the marble's contact callback when it touches a wall body.

- [ ] **Step 3: Implement Ghost 2-sync (enemies lose tracking after hit)**

Track when marble is hit by enemy. Add a `_ghostTrackingLostTimer` that, when > 0, makes all enemies ignore the marble:

```dart
if (synergy.hasTwoSync(RelicSchool.ghost) && _ghostTrackingLostTimer > 0) {
  _ghostTrackingLostTimer -= dt;
  // During this time, pass a fake marble position to enemy AI
  // (e.g., the marble's position from 1.5s ago, or a fixed point)
}
```

In the enemy AI update call, pass the real or fake position:
```dart
final targetPos = _ghostTrackingLostTimer > 0
    ? _lastMarblePosBeforeHit
    : marble!.body.position;
```

- [ ] **Step 4: Implement Nature 2-sync (tiles slow enemies)**

Track tiles the marble has crossed. Apply damping to enemies on those tiles:

```dart
if (synergy.hasTwoSync(RelicSchool.nature)) {
  final mgx = (marble!.body.position.x / 2).round();
  final mgy = (marble!.body.position.y / 2).round();
  _slowedTiles['$mgx,$mgy'] = 2.0; // 2s duration

  // Decay timers
  _slowedTiles.removeWhere((_, t) => t <= 0);
  for (final key in _slowedTiles.keys) {
    _slowedTiles[key] = _slowedTiles[key]! - dt;
  }

  // Slow enemies on marked tiles
  for (final enemy in _enemyBodies) {
    if (!enemy.isAlive) continue;
    final egx = (enemy.worldPosition.x / 2).round();
    final egy = (enemy.worldPosition.y / 2).round();
    if (_slowedTiles.containsKey('$egx,$egy')) {
      final vel = enemy.body.linearVelocity;
      enemy.body.linearVelocity = vel * 0.95; // gentle per-frame slowdown
    }
  }
}
```

- [ ] **Step 5: Verify 2-sync effects are noticeable**

Debug-assign 2 relics from one school, play an encounter. Verify:
- Wave: enemies near rippling tiles get pushed
- Steel: wall bounces push nearby enemies
- Ghost: after enemy contact, enemies wander aimlessly for ~1.5s
- Nature: tiles behind marble visibly slow enemies

- [ ] **Step 6: Commit**

```bash
git add -u
git commit -m "feat: implement 2-sync passive synergy effects for all schools"
```

---

## Task 11: Migrate Existing Relic Effects

**Files:**
- Modify: `lib/game/lissajous_game.dart` — update `_hasRelic()` calls to new types

- [ ] **Step 1: Update all existing relic effect checks**

Replace old relic type names with new ones throughout `lissajous_game.dart`:

| Old Check | New Check | Location |
|-----------|-----------|----------|
| `_hasRelic(RelicType.ghost)` | `_hasRelic(RelicType.ghostMarble)` | Fall forgiveness (~line 457) |
| `_hasRelic(RelicType.magnetism)` | `_hasRelic(RelicType.magnetism)` | No change needed |
| `_hasRelic(RelicType.grip)` | `_hasRelic(RelicType.groovedShell)` | Linear damping (~line 1064) |
| `_hasRelic(RelicType.heavy)` | `_hasRelic(RelicType.denseCore)` | Ramp force (~line 1069) |
| `_hasRelic(RelicType.bouncer)` | `_hasRelic(RelicType.resonantSkin)` | Wave excite multiplier (~line 1070) |
| `_hasRelic(RelicType.steelMarble)` | Remove entirely | Steel marble mode replaced by 3-sync |
| `_hasRelic(RelicType.tileChisel)` | `_hasRelic(RelicType.tileChisel)` | No change needed |

- [ ] **Step 2: Remove steel marble active mode**

Remove the `_steelTimer`, `_isSteel` tracking, and all steel marble collision logic from encounters. The Steel 3-sync charge attack (Task 7) replaces it.

- [ ] **Step 3: Update magnetism to target descent hole instead of goal**

In `_tickPlaying()`, change the magnetism check from pulling toward `_goalWorldPos` to pulling toward the nearest descent hole position:

```dart
if (_hasRelic(RelicType.magnetism)) {
  // Find nearest descent hole
  Vector2? nearest;
  double nearestDist = double.infinity;
  for (final hole in _descentHoleTiles) {
    final holeWorld = Vector2(hole.gx * 2.0, hole.gy * 2.0);
    final dist = (mPos - holeWorld).length;
    if (dist < nearestDist) {
      nearestDist = dist;
      nearest = holeWorld;
    }
  }
  if (nearest != null && nearestDist < 14.0) {
    final pull = (nearest - mPos).normalized() * 1.5;
    marble!.body.applyForce(pull);
  }
}
```

- [ ] **Step 4: Verify all migrated relics still work**

Run: `flutter analyze --no-fatal-infos`
Test each migrated relic manually in a run.

- [ ] **Step 5: Commit**

```bash
git add -u
git commit -m "refactor: migrate existing relic effects to new type names"
```

---

## Task 12: Integration Test & Polish

**Files:**
- Modify: `test/widget_test.dart` — update smoke test for new imports
- Manual testing of full roguelike loop

- [ ] **Step 1: Update smoke test**

The existing smoke test may break due to import changes. Update it to still verify `LissajousApp` launches.

- [ ] **Step 2: Run all tests**

Run: `flutter test`
Expected: All tests pass (smoke test + new unit tests)

- [ ] **Step 3: Full playtest checklist**

Play through a complete roguelike run and verify:

- [ ] Start run → Floor 0 loads with descent hole (no goal tile)
- [ ] Fall through descent hole → relic select overlay (3 options with school colors)
- [ ] Pick a relic → Floor 1 loads
- [ ] School indicator shows in HUD
- [ ] Floor 1 has encounter holes + exit hole
- [ ] Encounter hole → encounter arena loads with enemies
- [ ] Clear encounter → relic reward → advance
- [ ] Exit hole → advance to next floor
- [ ] Collect 2 same-school relics → "+" indicator, 2-sync effects active
- [ ] Collect 3 same-school relics → "⚡" indicator, cooldown ring appears
- [ ] Tap → ability activates, cooldown ring fills, "TAP" reappears after 8s
- [ ] Floor 3+ encounters → Orbiter and Anchor enemies appear
- [ ] Orbiter circles marble
- [ ] Anchor moves toward exit and resists pushing
- [ ] Fall off edge → run ends (or Ghost Marble saves)
- [ ] Run summary shows correctly

- [ ] **Step 4: Fix any issues found during playtesting**

- [ ] **Step 5: Final commit**

```bash
git add -u
git commit -m "chore: integration testing and polish for relic schools core"
```

---

## Summary

After completing all 12 tasks, the game has:
- ✅ 25 relics across 4 schools + 3 legendaries (data model)
- ✅ SynergyManager tracking school counts and synergy thresholds
- ✅ Descent-only progression (no goal tiles in roguelike)
- ✅ Pick-1-of-3 relic selection after each floor
- ✅ School-weighted relic offerings
- ✅ Encounter rewards from diversified schools
- ✅ All 4 tap abilities (wave shockwave, steel charge, ghost phase, nature vines)
- ✅ 8s cooldown with HUD ring
- ✅ All 4 passive 2-sync effects
- ✅ 2 new enemy types (Orbiter, Anchor)
- ✅ Existing relics migrated to new schools
- ✅ ResonanceMeter deleted
- ✅ WaveField conditional on Wave school relics

**Not in this plan (Plan 2):**
- Remaining enemies (Splitter, Warden, Mender, Mimic)
- Individual relic effects (Harmonic Pulse, Vine Bridge, Afterimage, etc.)
- Floor 0 school showcase (4 branching paths)
- Breakable wall blocks
- Legendary mutation offering (floors 3-4)
- Wave field performance optimizations (local radius, 30Hz tick, idle skip)
