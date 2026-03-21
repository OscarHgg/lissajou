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

  final schoolCounts = <RelicSchool, int>{};
  for (final type in owned) {
    final school = relicFor(type).school;
    if (school != RelicSchool.legendary) {
      schoolCounts[school] = (schoolCounts[school] ?? 0) + 1;
    }
  }

  final available = relicPool
      .where((r) =>
          r.school != RelicSchool.legendary && !ownedSet.contains(r.type))
      .toList();
  if (available.isEmpty) return [];

  final weights = available.map((r) {
    final schoolCount = schoolCounts[r.school] ?? 0;
    return 1.0 + schoolCount * 0.5;
  }).toList();

  final picked = <Relic>[];
  final indices = List.generate(available.length, (i) => i);
  for (int i = 0; i < 3 && indices.isNotEmpty; i++) {
    final totalWeight = indices.fold(0.0, (sum, idx) => sum + weights[idx]);
    var roll = rng.nextDouble() * totalWeight;
    int chosen = indices.last;
    for (final idx in indices) {
      roll -= weights[idx];
      if (roll <= 0) {
        chosen = idx;
        break;
      }
    }
    picked.add(available[chosen]);
    indices.remove(chosen);
  }

  return picked;
}

/// Pick a relic from a school the player doesn't have yet.
Relic pickEncounterReward({
  required List<RelicType> owned,
  required int seed,
}) {
  final rng = Random(seed);
  final ownedSchools = <RelicSchool>{};
  for (final type in owned) {
    ownedSchools.add(relicFor(type).school);
  }

  var targetSchools = [
    RelicSchool.wave,
    RelicSchool.steel,
    RelicSchool.ghost,
    RelicSchool.nature,
  ].where((s) => !ownedSchools.contains(s)).toList();
  if (targetSchools.isEmpty) {
    targetSchools = [
      RelicSchool.wave,
      RelicSchool.steel,
      RelicSchool.ghost,
      RelicSchool.nature,
    ];
  }

  final candidates = relicPool
      .where(
          (r) => targetSchools.contains(r.school) && !owned.contains(r.type))
      .toList();
  if (candidates.isEmpty) {
    final fallback = relicPool
        .where(
            (r) => r.school != RelicSchool.legendary && !owned.contains(r.type))
        .toList();
    return fallback[rng.nextInt(fallback.length)];
  }

  return candidates[rng.nextInt(candidates.length)];
}
