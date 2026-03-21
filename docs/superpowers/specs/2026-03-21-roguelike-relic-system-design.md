# Roguelike Relic System & Encounter Overhaul

**Date:** 2026-03-21
**Status:** Draft
**Approach:** "Marble Builds" (synergy schools) + legendary mutations

## Overview

Overhaul the roguelike loop to maximize replayability through a deep relic synergy system. Relics belong to 4 schools; collecting multiple from the same school unlocks passive and active synergies. Rare legendary mutations physically transform the marble. Enemy roster expands from 2 to 8 types across 3 difficulty tiers, with a counter-school cycle ensuring no single build dominates.

## Goals

- Infinite replayability via emergent build diversity
- Every run feels different based on relic choices
- Commit-vs-diversify tension in every relic pick
- Escalating challenge that demands specific strategies at higher floors
- Fix wave field performance issues
- Remove dead-on-arrival resonance/rhythmic tap mechanic

## Non-Goals (Phase 2+)

- Biome system (visual/physics variety per floor)
- Audio (rolling, bounce, ambient, chimes)
- Normal map lighting shader
- Online co-op

---

## 1. Relic Schools & Synergy System

### 1.1 School Architecture

4 schools, each with 5-6 relics. Each relic has a standalone effect. Collecting multiple from the same school triggers synergy bonuses:

| Threshold | Effect | Type |
|-----------|--------|------|
| 1 relic | Standalone effect only | Passive |
| 2 relics (same school) | 2-sync passive bonus activates | Passive |
| 3 relics (same school) | 3-sync active ability activates (tap to use) | Active, 8s cooldown |

Cross-school mixing is allowed — but synergies only trigger within a school. This creates a commit-vs-diversify tension: going deep gives powerful synergies, spreading gives breadth but no bonuses.

### 1.2 Schools

**Wave** — Vibration, resonance, force fields
- 2-sync: Wave ripples push nearby enemies
- 3-sync: Tap to create a shockwave that stuns all enemies for 2s

**Steel** — Impact, momentum, unstoppable force
- 2-sync: Wall bounces deal damage to nearby enemies
- 3-sync: Tap to charge — marble becomes a high-speed projectile for 2s

**Ghost** — Evasion, phasing, survival
- 2-sync: After taking a hit, enemies lose tracking for 1.5s
- 3-sync: Tap to phase through walls and enemies for 3s

**Nature** — Terrain, growth, area control
- 2-sync: Tiles the marble crosses slow enemies for 2s
- 3-sync: Tap to grow vine walls that block enemy paths for 5s

---

## 2. Relic Catalog

### 2.1 Wave School (5 relics)

| Relic | Effect |
|-------|--------|
| **Tremor Core** | Marble constantly vibrates nearby tiles, revealing hidden holes 2 tiles ahead |
| **Ripple Shield** | Enemies that touch a rippling tile get knocked back slightly |
| **Resonant Skin** | Wave push strength +50% (migrated from existing) |
| **Frequency Lock** | Wave field oscillation slows by 40% — waves travel further before damping |
| **Echo Chamber** | Waves that hit walls reflect back instead of dying; corridors become amplifiers |

### 2.2 Steel School (6 relics)

| Relic | Effect |
|-------|--------|
| **Dense Core** | Ramp forces halved — marble holds its line (migrated from existing) |
| **Battering Ram** | Marble deals 2x knockback to enemies on contact; higher speed = more force |
| **Iron Cladding** | First enemy hit per encounter is absorbed — marble takes no knockback |
| **Kinetic Harvest** | Bouncing off walls grants 1s of +30% speed; chain bounces to build momentum |
| **Magnetism** | Goal tile pulls marble from farther away (migrated from existing) |
| **Ricochet** | After hitting a wall, marble launches a phantom projectile that damages nearest enemy |

### 2.3 Ghost School (5 relics)

| Relic | Effect |
|-------|--------|
| **Ghost Marble** | First fall per floor is forgiven — marble respawns at last safe tile (migrated from existing) |
| **Afterimage** | When hit by an enemy, leave a decoy that attracts enemies for 3s |
| **Fade** | Standing still for 1.5s makes marble invisible to enemies until it moves |
| **Slippery Surface** | Reduced knockback from all enemy collisions |
| **Soul Link** | When an enemy falls off the edge, restore one use of Ghost Marble (if collected) |

### 2.4 Nature School (6 relics)

| Relic | Effect |
|-------|--------|
| **Grooved Shell** | Marble decelerates faster — easier to stop on target (migrated from existing) |
| **Root Grip** | Tiles the marble stops on become sticky — enemies crossing them move at 50% speed |
| **Tile Chisel** | Tap tiles in encounters to destroy them — enemies that walk onto void fall (migrated from existing) |
| **Overgrowth** | After clearing a floor, one random hole is filled in with a new tile on the next floor |
| **Bramble Trail** | Marble leaves thorns on the last 5 tiles it crossed; enemies on thorns take damage over time |
| **Seed Bomb** | When the marble falls, spawn a new tile where it landed — can create bridges over gaps |

### 2.5 Legendary Mutations (3, max 1 per run)

Offered around floors 3-4 (once per run, if no mutation held). Choosing a mutation costs the normal relic pick for that floor.

| Mutation | Effect |
|----------|--------|
| **Split Marble** | Control two smaller marbles with same tilt. Both must reach goal. Losing one continues the run with the other; losing both ends it. |
| **Giant Marble** | 2x size. Crushes enemies on contact. Can't fit through 1-tile corridors. Heavier = slower acceleration. |
| **Void Marble** | Tiles crumble 2s after the marble leaves them. Creates urgency — can't backtrack. Enemies behind you fall into the void. |

### 2.6 Notable Combos

These are emergent — not hard-coded. They arise from individual relic effects interacting:

- **Void Marble + Bramble Trail**: Tiles sprout thorns then crumble — enemies take damage as the floor disappears
- **Echo Chamber + Ripple Shield**: Waves bounce off walls AND push enemies — corridors become kill zones
- **Split Marble + Afterimage**: Two marbles each leaving decoys — enemies overwhelmed with targets
- **Giant Marble + Kinetic Harvest**: Massive marble that speeds up off walls — a wrecking ball
- **Tile Chisel + Seed Bomb**: Reshape the arena — destroy tiles under enemies, create bridges for yourself
- **Fade + Soul Link + Ghost Marble**: Full survival build — go invisible, bait enemies off edges, get revives

---

## 3. Enemy Types

### 3.1 Tier 1 — Floors 0-3 (Basic)

**Sentinel** (existing)
- Behavior: Beeline toward marble, capped speed
- Weak to: Steel (easy to knock off edges with momentum)
- Dangerous for: Nature (ignores terrain effects, keeps coming)

**Specter** (existing)
- Behavior: Random impulses + 30% marble bias
- Weak to: Ghost (evasion works well against random patterns)
- Dangerous for: Steel (unpredictable, hard to line up for rams)

### 3.2 Tier 2 — Floors 3-6 (Advanced)

**Orbiter**
- Behavior: Maintains ~3 tile radius around marble, periodically tightens circle for 1s every 4s
- Weak to: Wave (shockwave breaks the orbit pattern)
- Dangerous for: Ghost (circling means no safe direction to flee)

**Anchor**
- Behavior: Moves to goal tile, becomes heavy (high mass). Slow but very hard to push
- Weak to: Steel (charge attack can displace it)
- Dangerous for: Wave (too heavy for wave knockback to move)

**Splitter**
- Behavior: Slow approach. On first contact, splits into 2 smaller, faster versions
- Weak to: Nature (slow tiles + brambles handle the swarm)
- Dangerous for: Steel (ram triggers the split, making things worse)

### 3.3 Tier 3 — Floors 6+ (Elite)

**Warden**
- Behavior: Patrols a fixed path. If marble enters line of sight, charges at extreme speed. One-shot kill if it connects
- Weak to: Ghost (Fade makes invisible, phase dodges the charge)
- Dangerous for: Nature (charge ignores terrain effects)

**Mender**
- Behavior: Doesn't attack. Stays near other enemies, pulses heal aura every 3s. Rebuilds tiles destroyed by Tile Chisel
- Weak to: Wave (shockwave separates it from allies)
- Dangerous for: Nature (undoes terrain control, rebuilds chiseled tiles)

**Mimic**
- Behavior: Disguised as a floor tile. When marble rolls over it, activates as a fast Sentinel (1.5x speed)
- Weak to: Wave (Tremor Core reveals hidden mimics)
- Dangerous for: Ghost (triggers even during phase, fast enough to catch)

### 3.4 Counter-School Cycle

No school is universally best. Each has enemies it handles well and enemies that punish it:

- **Wave**: beats Orbiter, Mender, Mimic — weak to Anchor
- **Steel**: beats Sentinel, Anchor — weak to Specter, Splitter
- **Ghost**: beats Specter, Warden — weak to Orbiter, Mimic
- **Nature**: beats Splitter — weak to Sentinel, Warden, Mender

### 3.5 Encounter Scaling

| Floor | Enemy Count | Tiers Available |
|-------|-------------|-----------------|
| 0-1 | 1-2 | Tier 1 only |
| 2-3 | 2-3 | Tier 1 + introduce Tier 2 |
| 4-5 | 3-4 | Tier 1 + 2 mix |
| 6-7 | 3-4 | Introduce Tier 3 |
| 8+ | 4-5 | All tiers, harder compositions |

Arena size grows slightly with floor. More obstacle holes at higher floors. Corridors narrow on later floors. Multiple exits on floors 5+.

---

## 4. Roguelike Loop

### 4.1 Run Flow

1. **Start run** — initialize RunState with seed
2. **Floor 0** — hand-crafted intro layout, no enemies, teaches movement
3. **Complete floor** → relic offer (pick 1 of 3)
4. **Generate next floor** — procedural rooms with corridors, descent holes, enemies
5. **Player reaches goal OR falls into descent hole**
   - Goal: advance floor → relic offer
   - Descent hole: encounter arena → clear → relic reward → advance floor
6. **Floors 3-4**: legendary mutation offered alongside normal relic offer (once per run)
7. **Continue** until marble falls with no safety net (no Ghost Marble / out of uses)
8. **Run over** → summary screen (floors cleared, relics collected, score)

### 4.2 Relic Offering Rules

**After completing a floor (goal):**
- Offer 3 relics from the pool
- Weighted toward the player's existing schools (if you have 1 Wave relic, odds of seeing another increase slightly)
- Never guaranteed — player might be forced to diversify

**After clearing an encounter (descent hole):**
- Fixed reward shown before falling in (visible on the hole)
- Always from a school the player doesn't have yet — encounters tempt diversification
- Risk/reward: encounters are harder but give breadth

**Legendary mutation (floors 3-4):**
- Offered once per run if no mutation held
- Presented alongside the normal relic offer
- Player chooses: take the mutation OR take a normal relic
- Mutations are powerful but cost a relic pick

---

## 5. System Changes

### 5.1 Delete: ResonanceMeter

The rhythmic tapping mechanic is dead on arrival. Remove entirely:
- Delete `lib/game/resonance_meter.dart`
- Remove all references in `lissajous_game.dart` and any UI components

### 5.2 Conditional: WaveField

Keep the wave simulation system but only activate it when the player holds at least 1 Wave school relic:
- **No Wave relics**: WaveField not instantiated, zero CPU cost
- **Has Wave relics**: WaveField active, ripples visible on tiles

### 5.3 Wave Field Performance Fixes

When the wave field IS active, apply these optimizations:

1. **Local simulation radius**: Only simulate tiles within 6-tile radius of marble. Tiles outside radius have height 0. Cost is constant regardless of floor size.
2. **Reduced tick rate**: Wave update runs at 30Hz instead of every frame. Visual rendering interpolates between ticks for smooth display. Halves CPU cost.
3. **Skip when idle**: If no tile has |velocity| > 0.1, skip the entire update loop. Only wake when marble presses or a Wave relic triggers `excite()`.

### 5.4 Tap Mechanic

Replace the rhythmic tap system with a unified tap action:
- Tap = activate 3-sync ability (if the player has one)
- No 3-sync yet? Tap does nothing
- 8-second cooldown between activations
- HUD shows cooldown as a recharging ring around an ability icon

### 5.5 Relic System Refactor

Current `RelicType` enum and `Relic` class need expansion:
- Add `school` field to `Relic` (wave, steel, ghost, nature, legendary)
- Add `RelicEffect` system for applying passive effects each frame
- Add `SynergyManager` that tracks school counts and activates/deactivates synergy bonuses
- Active abilities (3-sync) need a cooldown timer and tap handler

### 5.6 Enemy System Expansion

Current `EnemyType` enum has sentinel and specter. Expand to 8 types:
- Each enemy type gets its own AI behavior in `EnemyAI.update()`
- Splitter needs spawn logic (create 2 mini-bodies on contact)
- Mimic needs hidden state + activation trigger
- Mender needs heal aura + tile rebuild logic
- Warden needs patrol path + line-of-sight detection + charge state
- Orbiter needs circular motion + tightening logic

### 5.7 Existing Relic Migration

| Current Relic | New School | Changes |
|---------------|------------|---------|
| Magnetism (LODESTONE) | Steel | No change to effect |
| Grooved Shell (GRIP) | Nature | No change to effect |
| Ghost Marble (GHOST) | Ghost | No change to effect |
| Dense Core (HEAVY) | Steel | No change to effect |
| Resonant Skin (BOUNCER) | Wave | No change to effect |
| Steel Marble | — | **Remove** (replaced by Steel 3-sync charge attack) |
| Tile Chisel | Nature | No change to effect |

---

## 6. Data Model Changes

### 6.1 Relic

```dart
enum RelicSchool { wave, steel, ghost, nature, legendary }

class Relic {
  final RelicType type;
  final String name;
  final String description;
  final RelicSchool school;
  // ... effect application handled by RelicEffect system
}
```

### 6.2 Synergy

```dart
class SynergyManager {
  Map<RelicSchool, int> schoolCounts;

  bool hasTwoSync(RelicSchool school) => (schoolCounts[school] ?? 0) >= 2;
  bool hasThreeSync(RelicSchool school) => (schoolCounts[school] ?? 0) >= 3;

  // Called each frame to apply passive synergy effects
  void applyPassiveSynergies(MarbleBody marble, List<EnemyBody> enemies, double dt);

  // Called on tap to trigger active synergy
  bool tryActivateAbility(); // returns false if on cooldown or no 3-sync
}
```

### 6.3 Enemy

```dart
enum EnemyType { sentinel, specter, orbiter, anchor, splitter, mender, warden, mimic }
enum EnemyTier { basic, advanced, elite }

// EnemyAI gains new switch cases for each type
// Mimic needs additional hidden/active state
// Splitter needs spawn callback
```

---

## 7. Testing Strategy

- **Unit tests**: SynergyManager (school counting, threshold detection), relic offering weights, encounter scaling formulas
- **Integration tests**: relic effect application (each relic modifies physics/behavior correctly), enemy AI behaviors, wave field conditional activation
- **Playtest scenarios**: full run with each school-focused build, legendary mutation runs, mixed-school runs
- **Performance**: wave field with local radius on a 50-tile floor, 5-enemy encounter frame time
