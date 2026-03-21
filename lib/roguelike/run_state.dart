import 'dart:math';
import 'relic.dart' show RelicType;

class RunState {
  final int runSeed;
  int floor = 0;
  final List<RelicType> relics = [];

  RunState() : runSeed = Random().nextInt(0x7FFFFFFF);
  RunState.seeded(this.runSeed);

  bool hasRelic(RelicType r) => relics.contains(r);

  /// Deterministic seed for the current floor.
  int get floorSeed => runSeed ^ (floor * 1000003);

  void collectRelic(RelicType r) {
    if (!relics.contains(r)) relics.add(r);
  }

  void advanceFloor() => floor++;
}
