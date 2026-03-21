import 'dart:math';
import 'relic_school.dart';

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

class Relic {
  final RelicType type;
  final String name;
  final String description;
  final RelicSchool school;

  const Relic(this.type, this.name, this.description, this.school);
}

const List<Relic> relicPool = [
  // Wave
  Relic(RelicType.harmonicPulse, 'HARMONIC PULSE',
      'Wave field pulses rhythmically, boosting marble speed on-beat',
      RelicSchool.wave),
  Relic(RelicType.rippleShield, 'RIPPLE SHIELD',
      'Taking a hit emits a defensive ripple that knocks enemies back',
      RelicSchool.wave),
  Relic(RelicType.resonantSkin, 'RESONANT SKIN',
      'Wave push strength increased by 50%',
      RelicSchool.wave),
  Relic(RelicType.frequencyLock, 'FREQUENCY LOCK',
      'Enemies near wave nodes are slowed 30%',
      RelicSchool.wave),
  Relic(RelicType.echoChamber, 'ECHO CHAMBER',
      'Wave bounces off walls twice before fading',
      RelicSchool.wave),

  // Steel
  Relic(RelicType.denseCore, 'DENSE CORE',
      'Ramp forces are halved — marble holds its line better',
      RelicSchool.steel),
  Relic(RelicType.batteringRam, 'BATTERING RAM',
      'High-speed wall impacts stun nearby enemies 1s',
      RelicSchool.steel),
  Relic(RelicType.ironCladding, 'IRON CLADDING',
      'First hit each room deals no damage',
      RelicSchool.steel),
  Relic(RelicType.kineticHarvest, 'KINETIC HARVEST',
      'Wall bounces restore a small amount of health',
      RelicSchool.steel),
  Relic(RelicType.magnetism, 'LODESTONE',
      'Goal tile pulls the marble from farther away',
      RelicSchool.steel),
  Relic(RelicType.ricochet, 'RICOCHET',
      'Wall bounces launch a projectile toward the nearest enemy',
      RelicSchool.steel),

  // Ghost
  Relic(RelicType.ghostMarble, 'GHOST MARBLE',
      'Your first fall this run is forgiven',
      RelicSchool.ghost),
  Relic(RelicType.afterimage, 'AFTERIMAGE',
      'Dodging leaves a decoy that draws enemy aggro 2s',
      RelicSchool.ghost),
  Relic(RelicType.fade, 'FADE',
      'Standing still for 1s makes you invisible to enemies',
      RelicSchool.ghost),
  Relic(RelicType.slipperySurface, 'SLIPPERY SURFACE',
      'Enemies on tiles you crossed slide and lose traction',
      RelicSchool.ghost),
  Relic(RelicType.soulLink, 'SOUL LINK',
      'When an enemy dies, heal 10% of max health',
      RelicSchool.ghost),

  // Nature
  Relic(RelicType.groovedShell, 'GROOVED SHELL',
      'Marble decelerates faster — easier to stop on target',
      RelicSchool.nature),
  Relic(RelicType.rootGrip, 'ROOT GRIP',
      'While stationary, marble anchors and resists knockback',
      RelicSchool.nature),
  Relic(RelicType.tileChisel, 'TILE CHISEL',
      'Tap tiles in encounters to remove them — enemies that wander onto the void fall',
      RelicSchool.nature),
  Relic(RelicType.vineBridge, 'VINE BRIDGE',
      'Cross 1-tile gaps by growing a temporary vine bridge',
      RelicSchool.nature),
  Relic(RelicType.brambleTrail, 'BRAMBLE TRAIL',
      'Leave thorns behind you that damage enemies who cross them',
      RelicSchool.nature),
  Relic(RelicType.sporeCloud, 'SPORE CLOUD',
      'Destroying a tile releases spores that slow nearby enemies',
      RelicSchool.nature),

  // Legendary
  Relic(RelicType.splitMarble, 'SPLIT MARBLE',
      'Marble splits into two — control both simultaneously',
      RelicSchool.legendary),
  Relic(RelicType.giantMarble, 'GIANT MARBLE',
      'Marble doubles in size, crushing enemies on contact',
      RelicSchool.legendary),
  Relic(RelicType.voidMarble, 'VOID MARBLE',
      'Marble erases tiles it crosses — the floor crumbles behind you',
      RelicSchool.legendary),
];

Relic relicFor(RelicType t) => relicPool.firstWhere((r) => r.type == t);

/// Pick up to 3 relics from the pool that are not yet collected.
/// Uses [seed] for deterministic shuffling.
List<Relic> pickRelicOffer(List<RelicType> owned, int seed) {
  final available = relicPool.where((r) => !owned.contains(r.type)).toList();
  if (available.isEmpty) return [];
  available.shuffle(Random(seed));
  return available.take(3).toList();
}
