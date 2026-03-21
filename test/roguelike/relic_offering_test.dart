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
    final owned = [RelicType.rippleShield, RelicType.resonantSkin];
    int waveCount = 0;
    for (int seed = 0; seed < 200; seed++) {
      final offer = buildRelicOffer(owned: owned, seed: seed);
      if (offer.any((r) => r.school == RelicSchool.wave)) waveCount++;
    }
    expect(waveCount, greaterThan(100));
  });

  test('does not offer legendary relics in normal offers', () {
    final offer = buildRelicOffer(owned: [], seed: 42);
    expect(offer.any((r) => r.school == RelicSchool.legendary), false);
  });

  test('encounter reward is from a school the player lacks', () {
    final owned = [RelicType.rippleShield, RelicType.resonantSkin];
    final reward = pickEncounterReward(owned: owned, seed: 42);
    expect(reward.school, isNot(RelicSchool.wave));
    expect(reward.school, isNot(RelicSchool.legendary));
  });
}
