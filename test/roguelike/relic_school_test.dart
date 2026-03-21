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
