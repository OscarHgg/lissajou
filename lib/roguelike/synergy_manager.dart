import 'relic.dart';
import 'relic_school.dart';

class SynergyManager {
  static const double cooldownDuration = 8.0;

  final Map<RelicSchool, int> _counts = {};
  double _cooldownRemaining = 0.0;

  RelicSchool? get activeSchool {
    for (final school in [
      RelicSchool.wave,
      RelicSchool.steel,
      RelicSchool.ghost,
      RelicSchool.nature,
    ]) {
      if (hasThreeSync(school)) return school;
    }
    return null;
  }

  int schoolCount(RelicSchool school) => _counts[school] ?? 0;
  bool hasTwoSync(RelicSchool school) => schoolCount(school) >= 2;
  bool hasThreeSync(RelicSchool school) => schoolCount(school) >= 3;

  bool get canActivate => activeSchool != null && _cooldownRemaining <= 0;
  double get cooldownFraction =>
      activeSchool == null
          ? 0.0
          : (_cooldownRemaining / cooldownDuration).clamp(0.0, 1.0);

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
      _cooldownRemaining =
          (_cooldownRemaining - dt).clamp(0.0, cooldownDuration);
    }
  }

  void reset() {
    _counts.clear();
    _cooldownRemaining = 0.0;
  }
}
