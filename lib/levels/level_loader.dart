import '../game/lissajous_game.dart';
import 'level_data.dart';
import 'level_01.dart';
import 'level_02.dart';
import 'level_03.dart';
import 'level_04.dart';
import 'level_05.dart';
import 'level_06.dart';
import 'level_07.dart';

final List<LevelData> allLevels = [level01, level02, level03, level04, level05, level06, level07];

/// Loads all components for [data] into [game].
/// Removes any existing level components first.
Future<void> loadLevel(LissajousGame game, LevelData data) async {
  await game.loadLevelData(data);
}
