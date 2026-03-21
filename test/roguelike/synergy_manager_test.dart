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
      sm.updateRelics([
        RelicType.rippleShield,
        RelicType.resonantSkin,
        RelicType.echoChamber,
      ]);
      expect(sm.hasTwoSync(RelicSchool.wave), true);
      expect(sm.hasThreeSync(RelicSchool.wave), true);
      expect(sm.activeSchool, RelicSchool.wave);
    });

    test('mixed schools — no synergies', () {
      final sm = SynergyManager();
      sm.updateRelics([
        RelicType.rippleShield,
        RelicType.denseCore,
        RelicType.ghostMarble,
      ]);
      expect(sm.hasTwoSync(RelicSchool.wave), false);
      expect(sm.hasTwoSync(RelicSchool.steel), false);
      expect(sm.hasTwoSync(RelicSchool.ghost), false);
    });

    test('cooldown starts ready', () {
      final sm = SynergyManager();
      sm.updateRelics([
        RelicType.rippleShield,
        RelicType.resonantSkin,
        RelicType.echoChamber,
      ]);
      expect(sm.canActivate, true);
    });

    test('activation triggers cooldown', () {
      final sm = SynergyManager();
      sm.updateRelics([
        RelicType.rippleShield,
        RelicType.resonantSkin,
        RelicType.echoChamber,
      ]);
      final activated = sm.tryActivate();
      expect(activated, true);
      expect(sm.canActivate, false);
      expect(sm.cooldownFraction, closeTo(1.0, 0.01));
    });

    test('cooldown recovers over time', () {
      final sm = SynergyManager();
      sm.updateRelics([
        RelicType.rippleShield,
        RelicType.resonantSkin,
        RelicType.echoChamber,
      ]);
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
      expect(sm.hasTwoSync(RelicSchool.legendary), false);
    });
  });
}
