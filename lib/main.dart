import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/orbfall_game.dart';
import 'roguelike/encounter_data.dart';
import 'roguelike/maze_generator.dart';
import 'roguelike/relic.dart';
import 'roguelike/relic_offering.dart';
import 'roguelike/relic_school.dart';
import 'roguelike/run_state.dart';
import 'ui/encounter_result_overlay.dart';
import 'ui/relic_select_overlay.dart';
import 'ui/hud_overlay.dart';
import 'ui/main_menu.dart';
import 'ui/run_summary_overlay.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const OrbfallApp());
}

class OrbfallApp extends StatelessWidget {
  const OrbfallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GameRoot(),
    );
  }
}

class GameRoot extends StatefulWidget {
  const GameRoot({super.key});

  @override
  State<GameRoot> createState() => _GameRootState();
}

class _GameRootState extends State<GameRoot> {
  late final OrbfallGame _game;
  bool _showMenu = true;

  // ── Roguelike state ───────────────────────────────────────────────────────
  RunState? _runState;
  bool _showRunSummary     = false;
  bool _showEncounterResult = false;
  RelicType? _pendingEncounterReward;
  List<Relic>? _pendingRelicOffer;
  bool _showRelicSelect = false;

  @override
  void initState() {
    super.initState();
    _game = OrbfallGame();
    _game.onPhaseChange      = _onPhaseChange;
    _game.onLevelComplete    = _onLevelComplete;
    _game.onEncounterCleared = _onEncounterCleared;
  }

  void _onPhaseChange(GamePhase phase) {
    if (!mounted) return;
    // Defer setState to avoid calling it during the game's update/layout pass.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _showMenu = phase == GamePhase.menu;
        if (phase == GamePhase.lost) _showRunSummary = true;
      });
    });
  }

  void _onLevelComplete(double elapsed, int stars) {
    if (!mounted) return;
    final run = _runState!;

    // Floor 0 school showcase: grant the starter relic and skip relic selection.
    final starterSchool = _game.pendingStarterSchool;
    if (starterSchool != null) {
      _game.pendingStarterSchool = null;
      final starterRelic = _starterRelicForSchool(starterSchool);
      run.collectRelic(starterRelic);
      _game.updateRelics(run.relics);
      _advanceRoguelikeFloor();
      return;
    }

    final offer = buildRelicOffer(
      owned: run.relics,
      seed: run.floorSeed ^ 0xABCD,
    );
    setState(() {
      _pendingRelicOffer = offer;
      _showRelicSelect = true;
    });
  }

  /// Maps each school to its designated starter relic.
  RelicType _starterRelicForSchool(RelicSchool school) {
    return switch (school) {
      RelicSchool.wave   => RelicType.rippleShield,
      RelicSchool.steel  => RelicType.kineticHarvest,
      RelicSchool.ghost  => RelicType.slipperySurface,
      RelicSchool.nature => RelicType.vineBridge,
      RelicSchool.legendary => RelicType.rippleShield, // fallback; unreachable
    };
  }

  void _onRelicSelected(RelicType type) {
    final run = _runState!;
    run.collectRelic(type);
    _game.updateRelics(run.relics);
    setState(() {
      _showRelicSelect = false;
      _pendingRelicOffer = null;
    });
    _advanceRoguelikeFloor();
  }

  void _onEncounterCleared(DescentHole hole, RelicType reward) {
    if (!mounted) return;
    final run = _runState!;
    run.collectRelic(reward);
    _game.updateRelics(run.relics);
    setState(() {
      _pendingEncounterReward = reward;
      _showEncounterResult    = true;
    });
  }

  // ── Roguelike helpers ────────────────────────────────────────────────────

  void _startRoguelikeRun() {
    final run = RunState();
    _runState = run;
    _game.initRun([]);
    final result = generateRogueFloor(run.floor, run.floorSeed);
    setState(() {
      _showMenu            = false;
      _showRunSummary      = false;
      _showEncounterResult = false;
      _showRelicSelect     = false;
      _pendingRelicOffer   = null;
    });
    _game.currentFloor = run.floor;
    _game.loadRogueFloor(result);
  }

  void _advanceRoguelikeFloor() {
    final run = _runState!;
    run.advanceFloor();
    _game.updateRelics(run.relics);
    final result = generateRogueFloor(run.floor, run.floorSeed);
    _game.currentFloor = run.floor;
    _game.loadRogueFloor(result);
    setState(() {}); // rebuild to update background color for new floor
  }

  Color _backgroundForFloor(int floor) {
    // Start light, darken with depth.
    final t = (floor / 10.0).clamp(0.0, 0.8); // max 80% darkened
    const base = Color(0xFFCDD9E5);
    return Color.lerp(base, const Color(0xFF1A1A2A), t)!;
  }

  void _endRoguelikeRun() {
    setState(() {
      _showRunSummary      = false;
      _showEncounterResult = false;
      _showRelicSelect     = false;
      _pendingRelicOffer   = null;
      _runState            = null;
    });
    _game.returnToMenu();
  }

  @override
  Widget build(BuildContext context) {
    if (_showMenu) {
      return MainMenu(onStart: _startRoguelikeRun);
    }

    return Scaffold(
      backgroundColor: _backgroundForFloor(_game.currentFloor),
      body: Stack(
        children: [
          GameWidget(game: _game),
          HudOverlay(game: _game),
          if (_showEncounterResult && _pendingEncounterReward != null)
            EncounterResultOverlay(
              reward: _pendingEncounterReward!,
              onDescend: () {
                setState(() => _showEncounterResult = false);
                _advanceRoguelikeFloor();
              },
            ),
          if (_showRelicSelect && _pendingRelicOffer != null)
            RelicSelectOverlay(
              offers: _pendingRelicOffer!,
              onSelected: _onRelicSelected,
            ),
          if (_showRunSummary)
            RunSummaryOverlay(
              floorsCleared: _runState?.floor ?? 0,
              relicsCollected: _runState?.relics ?? [],
              onNewRun: _startRoguelikeRun,
              onMainMenu: _endRoguelikeRun,
            ),
        ],
      ),
    );
  }
}
