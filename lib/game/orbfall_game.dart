import 'dart:math';
import 'package:flame/components.dart' hide Vector2;
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/painting.dart';
import '../input/tilt_controller.dart';
import '../levels/level_data.dart';
import '../roguelike/encounter_data.dart';
import '../roguelike/encounter_generator.dart';
import '../roguelike/relic.dart';
import '../roguelike/relic_school.dart';
import '../roguelike/synergy_manager.dart';
import 'components/bridge_tile.dart';
import 'components/crumbling_tile.dart';
import 'components/descent_hole_tile.dart';
import 'components/enemy_body.dart';
import 'components/floor_tile.dart';
import 'components/goal_tile.dart';
import 'components/marble.dart';
import 'iso_utils.dart';
import 'wave_field.dart';

// Default ramp gravitational multiplier (may be halved by Heavy relic).
const double _baseRampForce = 0.4;

// ── Game state ────────────────────────────────────────────────────────────────

enum GamePhase { countdown, playing, falling, lost, complete, menu, encounter, descending }

// ── IsoWorld — plain Dart class, renders all iso objects depth-sorted ─────────

class IsoWorld {
  final List<FloorTile> floors = [];
  GoalTile? goal;
  MarbleRenderer? marble;
  WaveField? waveField;

  /// Second wave field for interference mode (pulses alternate between A/B).
  WaveField? waveFieldB;

  /// Bridge tiles — gaps that become passable when interference activates them.
  final List<BridgeTile> bridgeTiles = [];

  /// Visual markers for descent holes — reuse GoalTile(isHole:true) so they
  /// render identically to the level exit and depth-sort correctly.
  final List<GoalTile> descentGoalTiles = [];

  /// Crumbling tile visuals — rendered alongside floor tiles.
  final List<CrumblingTile> crumblingTiles = [];

  /// Enemy visuals rendered after the marble each frame.
  final List<EnemyRenderer> enemyRenderers = [];

  /// Static per-tile gz heights — used to build the slope rendering closure.
  Map<String, double> tileHeights = {};

  Vector2 cameraTarget = Vector2.zero();
  Vector2 _cameraPos = Vector2.zero();
  bool _cameraInitialized = false;

  static const double _cameraLerpSpeed = 5.0;

  double screenW;
  double screenH;

  IsoWorld({required this.screenW, required this.screenH});

  Vector2 get cameraOffset =>
      Vector2(screenW / 2 - _cameraPos.x, screenH / 2 - _cameraPos.y);

  void updateCamera(double dt) {
    if (!_cameraInitialized) {
      _cameraPos = cameraTarget.clone();
      _cameraInitialized = true;
      return;
    }
    final t = (_cameraLerpSpeed * dt).clamp(0.0, 1.0);
    _cameraPos.x += (cameraTarget.x - _cameraPos.x) * t;
    _cameraPos.y += (cameraTarget.y - _cameraPos.y) * t;
  }

  void update(double dt) {
    marble?.update(dt); // air physics + fall animation — runs every frame
    goal?.update(dt);
    waveField?.update(dt);
    waveFieldB?.update(dt);
    for (final b in bridgeTiles) { b.update(dt); }
    for (final g in descentGoalTiles) { g.update(dt); }
    for (final c in crumblingTiles) { c.update(dt); }
  }

  void render(Canvas canvas) {
    final offset = cameraOffset;
    const cullPad = 256.0;
    final cullRect = Rect.fromLTWH(
        -cullPad, -cullPad, screenW + cullPad * 2, screenH + cullPad * 2);

    // When the marble is falling its visual position diverges from physics.
    // Split floor rendering around the marble's visual depth so tiles that
    // are "in front" of the marble correctly render on top of it.
    final isFalling = marble?.state == MarbleState.falling;
    final marbleVD  = isFalling ? (marble!.visualDepth) : null;

    // Bilinear height sampler — sums both wave fields so interference is visible.
    final wf  = waveField;
    final wfB = waveFieldB;
    double Function(double, double)? heightAt;
    if (wf != null) {
      heightAt = (double sgx, double sgy) {
        final x0 = sgx.floor(), x1 = x0 + 1;
        final y0 = sgy.floor(), y1 = y0 + 1;
        final fx = sgx - x0, fy = sgy - y0;
        double h(int gx, int gy) =>
            wf.heightAt(gx, gy) + (wfB?.heightAt(gx, gy) ?? 0.0);
        return h(x0, y0) * (1 - fx) * (1 - fy)
             + h(x1, y0) * fx       * (1 - fy)
             + h(x0, y1) * (1 - fx) * fy
             + h(x1, y1) * fx       * fy;
      };
    }

    // Bilinear static-gz sampler — gives each sub-tile corner its correct
    // platform height so ramps render as smooth diagonals, not steps.
    // For positions outside the tile set (ramp edge corners that extend into
    // void), nearest-neighbour fallback: search same column then same row so
    // the ramp gradient continues rather than snapping to gz=0.
    final th = tileHeights;
    double Function(double, double)? staticGzAt;
    if (th.isNotEmpty) {
      double gzNearest(int x, int y) {
        final direct = th['$x,$y'];
        if (direct != null) return direct;
        // Search same column (y varies) then same row (x varies).
        for (int d = 1; d <= 3; d++) {
          final a = th['$x,${y - d}'];
          if (a != null) return a;
          final b = th['$x,${y + d}'];
          if (b != null) return b;
        }
        for (int d = 1; d <= 3; d++) {
          final a = th['${x - d},$y'];
          if (a != null) return a;
          final b = th['${x + d},$y'];
          if (b != null) return b;
        }
        return 0.0;
      }

      staticGzAt = (double sgx, double sgy) {
        final x0 = sgx.floor(), x1 = x0 + 1;
        final y0 = sgy.floor(), y1 = y0 + 1;
        final fx = sgx - x0, fy = sgy - y0;
        return gzNearest(x0, y0) * (1 - fx) * (1 - fy)
             + gzNearest(x1, y0) * fx       * (1 - fy)
             + gzNearest(x0, y1) * (1 - fx) * fy
             + gzNearest(x1, y1) * fx       * fy;
      };
    }

    void drawTile(FloorTile f) {
      final pos = isoToScreen(f.gx, f.gy, f.gz);
      if (!cullRect.contains(Offset(pos.x + offset.x, pos.y + offset.y))) return;
      f.renderIso(canvas, offset, heightAt, staticGzAt);
    }

    // Pass 1: floor tiles behind/at the marble's depth.
    for (final f in floors) {
      if (isFalling && f.depth > marbleVD!) continue;
      drawTile(f);
    }

    // Crumbling tiles — rendered at same depth as floor tiles.
    for (final c in crumblingTiles) {
      if (c.state == CrumbleState.fallen) continue;
      c.renderIso(canvas, offset);
    }

    // Goal and descent hole markers: hole-type tiles have no opaque fill so
    // always render them before the marble — marble always appears on top.
    final goalDepth = goal?.depth;
    final goalIsHole = goal?.isHole ?? false;
    if (!isFalling || goalIsHole || (goalDepth != null && goalDepth <= marbleVD!)) {
      goal?.renderIso(canvas, offset);
    }
    for (final g in descentGoalTiles) {
      g.renderIso(canvas, offset);
    }

    // Pass 3: marble.
    marble?.renderIso(canvas, offset);

    // Pass 4 (falling only): tiles + non-hole goal visually in front of marble.
    if (isFalling) {
      for (final f in floors) {
        if (f.depth > marbleVD!) drawTile(f);
      }
      if (!goalIsHole && goalDepth != null && goalDepth > marbleVD!) {
        goal!.renderIso(canvas, offset);
      }
    }

    // Bridge tiles — rendered at the same depth as floor tiles.
    for (final b in bridgeTiles) {
      b.renderIso(canvas, offset);
    }

    // Enemies — rendered after marble (always on surface).
    for (final e in enemyRenderers) {
      e.renderIso(canvas, offset);
    }

    // Top vignette — far side of island fades into sky.
    // Only top 40% of screen, matching the isometric vanishing point.
    final vignetteRect = Rect.fromLTWH(0, 0, screenW, screenH * 0.4);
    canvas.drawRect(
      vignetteRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x88CDD9E5), Color(0x00CDD9E5)],
        ).createShader(vignetteRect),
    );
  }

}

// ── Thin Flame Component wrapper around IsoWorld ──────────────────────────────

class _IsoRenderComponent extends Component {
  final IsoWorld isoWorld;
  _IsoRenderComponent(this.isoWorld);

  @override
  void update(double dt) => isoWorld.update(dt);

  @override
  void render(Canvas canvas) => isoWorld.render(canvas);
}

// ── Main game ─────────────────────────────────────────────────────────────────

class OrbfallGame extends Forge2DGame with TapCallbacks {
  OrbfallGame() : super(gravity: Vector2.zero(), zoom: 10.0);

  final TiltController _tilt = TiltController();
  IsoWorld? _isoWorld;
  LevelData? _pendingLevel;
  RogueFloorResult? _pendingRogueFloor;

  LevelData? _currentLevel;
  MarbleBody? _marbleBody;
  Set<String> _islandTiles = {};
  Map<String, double> _tileHeights = {};

  GamePhase _phase = GamePhase.menu;
  double _countdown = 3.0;
  double _elapsedTime = 0;
  int _failCount = 0;
  double _deathTimer = 0.0;

  // Hold-to-charge tap state.
  Vector2? _heldTapGrid;
  double   _heldDuration = 0;

  // ── Relic state ──────────────────────────────────────────────────────────────
  List<RelicType> activeRelics = [];
  final SynergyManager synergy = SynergyManager();
  bool _ghostConsumed = false;
  double _rampForce = _baseRampForce;
  double _waveExciteMultiplier = 1.0;
  Vector2? _marbleSpawnPos;
  Vector2? _goalWorldPos;

  bool _hasRelic(RelicType r) => activeRelics.contains(r);

  // ── Encounter state ────────────────────────────────────────────────────────
  List<DescentHoleTile> _descentHoleTiles = [];
  List<DescentHole> _holeData = [];
  DescentHole? _activeEncounter;
  List<EnemyBody> _enemyBodies = [];
  List<EnemyAI> _enemyAIs = [];
  DescentHoleTile? _encounterExitHole;

  // Entry animation state.
  GamePhase _postCountdownPhase = GamePhase.playing;
  DescentHole? _pendingDescentHole;

  // 3-sync ability effect state.
  double _abilityTimer = 0.0;
  RelicSchool? _activeAbilityEffect;

  // Tile chisel (tileChisel relic): 3 removals per run.
  int _chiselCharges = 3;

  // ── Crumbling tiles ───────────────────────────────────────────────────────
  final List<CrumblingTile> _crumblingTiles = [];
  final Map<String, CrumblingTile> _crumblingTileMap = {};

  // ── Floor 0 wave field demo ───────────────────────────────────────────────
  Set<String>? _waveTileKeys;
  double _waveExciteTimer = 0;

  // ── 2-sync passive effect state ──────────────────────────────────────────
  // Ghost 2-sync: enemies lose tracking after marble is hit.
  double _ghostTrackingLostTimer = 0.0;
  Vector2? _lastMarblePosBeforeHit;

  // Nature 2-sync: tiles the marble crosses slow enemies.
  final Map<String, double> _slowedTiles = {};

  void Function(DescentHole hole, RelicType reward)? onEncounterCleared;

  /// Set after marble falls into a Floor 0 school showcase hole.
  /// main.dart reads this to grant the starter relic before advancing.
  RelicSchool? pendingStarterSchool;

  /// Current roguelike floor number — used by main.dart for background darkening.
  int currentFloor = 0;

  /// Call at the start of a new roguelike run to reset run-scoped state.
  void initRun(List<RelicType> relics) {
    activeRelics = List.of(relics);
    synergy.updateRelics(relics);
    _ghostConsumed = false;
    _chiselCharges = 3;
  }

  /// Update relics between floors (ghost NOT reset — it persists for the run).
  void updateRelics(List<RelicType> relics) {
    activeRelics = List.of(relics);
    synergy.updateRelics(relics);
  }

  bool _useGyroscope    = false;
  bool _useInterference = false;
  int  _interferenceNextTap  = 0;  // 0 = next tap pulses field A, 1 = field B
  int  _interferenceCharges  = 2;
  static const int    _maxCharges       = 3;
  static const double _chargeRefillTime = 3.5; // seconds per charge
  double _chargeRefillTimer = 0;
  Map<String, BridgeTile> _bridgeTileMap = {};

  // Magnetic tile state.
  Set<String> _magneticTiles = {};
  bool        _isMarbleLocked  = false;
  Vector2?    _lockedTileCenter;

  double _tapCooldown = 0.0;

  void Function(GamePhase)? onPhaseChange;
  void Function(double elapsedSeconds, int stars)? onLevelComplete;

  GamePhase get phase => _phase;
  double get elapsedTime => _elapsedTime;
  int get failCount => _failCount;

  // Gyroscope getters — used by HudOverlay.
  bool    get showTiltIndicator => _useGyroscope;
  Vector2 get tiltGravity       => _tilt.gravity;
  bool    get isMarbleLocked    => _isMarbleLocked;

  // Interference getters — used by HudOverlay.
  bool get showInterference      => _useInterference;
  int  get interferenceCharges   => _interferenceCharges;
  int  get interferenceMaxCharges => _maxCharges;
  int  get interferenceNextTap   => _interferenceNextTap; // 0=A, 1=B

  // Synergy getters — used by HudOverlay for ability button.
  bool        get hasActiveAbility      => synergy.activeSchool != null;
  RelicSchool? get activeAbilitySchool  => synergy.activeSchool;
  double      get abilityCooldownFraction => synergy.cooldownFraction;
  bool        get canActivateAbility    => synergy.canActivate;


  @override
  Color backgroundColor() => const Color(0xFFCDD9E5);

  @override
  Future<void> onLoad() async {
    _isoWorld = IsoWorld(screenW: size.x, screenH: size.y);
    await add(_IsoRenderComponent(_isoWorld!));
    _tilt.init();
    final pendingRogue = _pendingRogueFloor;
    if (pendingRogue != null) {
      _pendingRogueFloor = null;
      await loadRogueFloor(pendingRogue);
      return;
    }
    final pending = _pendingLevel;
    if (pending != null) {
      _pendingLevel = null;
      await loadLevelData(pending);
    }
  }

  @override
  void onRemove() {
    _tilt.dispose();
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _tilt.update(dt);
    synergy.update(dt);

    // 3-sync ability timer.
    if (_abilityTimer > 0) {
      _abilityTimer -= dt;
      // While wave shockwave is active, stun enemies with high damping.
      if (_activeAbilityEffect == RelicSchool.wave) {
        for (final enemy in _enemyBodies) {
          if (enemy.isAlive) enemy.body.linearDamping = 20.0;
        }
      }
      if (_abilityTimer <= 0) {
        _deactivateAbilityEffect();
      }
    }

    switch (_phase) {
      case GamePhase.countdown:
        _tickCountdown(dt);
      case GamePhase.playing:
        _tickPlaying(dt);
      case GamePhase.falling:
        _tickFalling(dt);
      case GamePhase.encounter:
        _tickEncounter(dt);
      case GamePhase.descending:
        _tickDescending(dt);
      case GamePhase.complete:
      case GamePhase.menu:
        break;
      case GamePhase.lost:
        _tickFalling(dt); // keep marble fall animation running behind overlay
    }

    world.gravity = (_useGyroscope &&
            (_phase == GamePhase.playing || _phase == GamePhase.encounter))
        ? _tilt.gravity
        : Vector2.zero();

    if (_tapCooldown > 0) _tapCooldown -= dt;

    final iso = _isoWorld;
    if (iso == null) return;
    if (_marbleBody != null) {
      final pos = _marbleBody!.worldPosition;
      // Keep staticGz current every frame so the marble renders at the correct
      // platform height during countdown, playing, and complete phases.
      if (_tileHeights.isNotEmpty) {
        final fgx = pos.x / 2, fgy = pos.y / 2;
        final x0 = fgx.floor(), x1 = x0 + 1;
        final y0 = fgy.floor(), y1 = y0 + 1;
        final fx = fgx - x0, fy = fgy - y0;
        iso.marble?.staticGz =
            _gzNearest(x0, y0) * (1 - fx) * (1 - fy)
          + _gzNearest(x1, y0) * fx       * (1 - fy)
          + _gzNearest(x0, y1) * (1 - fx) * fy
          + _gzNearest(x1, y1) * fx       * fy;
      }
      final gz = iso.marble?.staticGz ?? 0.0;
      iso.cameraTarget = isoToScreen(pos.x / 2, pos.y / 2, gz);
    }
    iso.updateCamera(dt);

  }

  void _tickCountdown(double dt) {
    _countdown -= dt;
    if (_countdown <= 0) {
      if (_postCountdownPhase == GamePhase.encounter) {
        // Give the marble a small forward impulse so it enters with inertia.
        _marbleBody?.body.applyLinearImpulse(Vector2(3.0, 0));
      }
      _setPhase(_postCountdownPhase);
    }
  }

  void _tickDescending(double dt) {
    if (_isoWorld!.marble?.state == MarbleState.done) {
      final hole = _pendingDescentHole!;
      _pendingDescentHole = null;
      if (_activeEncounter != null) {
        // Falling through encounter exit hole — encounter cleared.
        final enc = _activeEncounter!;
        _setPhase(GamePhase.complete); // pause physics
        onEncounterCleared?.call(enc, enc.reward!);
      } else if (hole.isExit) {
        // Store starterSchool for Floor 0 school showcase holes.
        pendingStarterSchool = hole.starterSchool;
        // Exit hole — advance to next floor.
        _setPhase(GamePhase.complete);
        onLevelComplete?.call(_elapsedTime, _starsForTime(_elapsedTime));
      } else {
        // Encounter hole — enter the encounter arena.
        _enterEncounter(hole);
      }
    }
  }

  void _tickPlaying(double dt) {
    _elapsedTime += dt;
    final marbleBody = _marbleBody;
    if (marbleBody == null) return;
    // Clear wall bounce flag each frame (consumed by encounter tick for Steel 2-sync).
    marbleBody.wallBounced = false;

    final pos = marbleBody.worldPosition;
    final renderer = _isoWorld!.marble;
    if (renderer == null) return;

    // Off-edge detection: check center + 4 compass edge points of the marble.
    // All five must be off the island before triggering — gives a natural buffer
    // equal to the marble's physics radius so the fall feels visually correct.
    if (!_marbleOnIsland(pos)) {
      // Ghost relic: forgive the first fall of the run by teleporting back to spawn.
      if (_hasRelic(RelicType.ghostMarble) && !_ghostConsumed) {
        _ghostConsumed = true;
        final spawn = _marbleSpawnPos!;
        marbleBody.body.setTransform(Vector2(spawn.x, spawn.y), 0);
        marbleBody.body.linearVelocity.setZero();
        return; // stay in playing phase
      }
      renderer.startFall(marbleBody.linearVelocity.clone());
      _failCount++;
      _deathTimer = 1.0;
      _setPhase(GamePhase.falling);
      return;
    }

    // Magnetism relic: pull toward nearest descent hole (or goal as fallback).
    if (_hasRelic(RelicType.magnetism)) {
      Vector2? nearest;
      double nearestDist = double.infinity;
      // Prefer descent holes — roguelike floors use these as exits.
      for (final hole in _holeData) {
        final holeWorld = Vector2(hole.gx * 2.0, hole.gy * 2.0);
        final dist = (pos - holeWorld).length;
        if (dist < nearestDist) {
          nearestDist = dist;
          nearest = holeWorld;
        }
      }
      // Fall back to goal position if no descent holes.
      if (nearest == null && _goalWorldPos != null) {
        nearest = _goalWorldPos;
        nearestDist = (pos - _goalWorldPos!).length;
      }
      if (nearest != null && nearestDist > 0.1 && nearestDist < 14.0) {
        marbleBody.body.applyForce((nearest - pos).normalized() * 1.5);
      }
    }

    // Goal detection (skipped when no goal tile — roguelike uses exit descent holes).
    final goal = _isoWorld!.goal;
    if (goal != null && _goalWorldPos != null && goal.marbleInRange(pos)) {
      if (_useGyroscope) {
        // Roguelike hole goal: fall straight in, then advance floor.
        _heldTapGrid = null;
        renderer.startFall(Vector2.zero());
        _setPhase(GamePhase.falling);
      } else if (marbleBody.linearVelocity.length < 1.5) {
        // Wave/tap goal: marble must slow to a stop over the tile.
        marbleBody.body.linearDamping = 20.0;
        marbleBody.body.linearVelocity.setZero();
        _heldTapGrid = null;
        _setPhase(GamePhase.complete);
        onLevelComplete?.call(_elapsedTime, _starsForTime(_elapsedTime));
      }
      return;
    }

    // Ramp gravity: push marble downhill along the static gz gradient.
    if (_tileHeights.isNotEmpty && !renderer.isAirborne) {
      final fgx  = pos.x / 2;
      final fgy  = pos.y / 2;
      final dzdx = _bilinearGz(fgx + 1, fgy) - _bilinearGz(fgx - 1, fgy);
      final dzdy = _bilinearGz(fgx, fgy + 1) - _bilinearGz(fgx, fgy - 1);
      marbleBody.body.applyForce(
          Vector2(-dzdx * wallH * _rampForce, -dzdy * wallH * _rampForce));
    }

    // Wave field: press the tile under the marble and apply local slope force.
    final wf = _isoWorld!.waveField;
    if (wf != null) {
      final gx = (pos.x / 2).round();
      final gy = (pos.y / 2).round();
      // Slope force only while grounded — airborne marble isn't steered by waves.
      if (!renderer.isAirborne) {
        marbleBody.body.applyForce(wf.slopeForce(pos.x, pos.y));
      }

      // Air launch: if the tile under the marble is surging upward fast enough,
      // launch the marble off the surface.
      final tileVel = wf.velocityAt(gx, gy);
      if (tileVel > 90.0 && !renderer.isAirborne) {
        renderer.launch(tileVel * 0.35);
      }
    }

    // Magnetic tile snapping: lock marble to tile center until tilt threshold.
    if (_magneticTiles.isNotEmpty) {
      if (_isMarbleLocked) {
        // Centering spring — pulls marble toward locked tile center each frame.
        final center = _lockedTileCenter!;
        final diff = center - pos;
        marbleBody.body.applyForce(diff * 25.0);
        marbleBody.body.linearDamping = 20.0;
        // Unlock when device tilt exceeds threshold; kick marble in tilt direction.
        if (_tilt.gravity.length > 6.0) {
          _isMarbleLocked = false;
          _lockedTileCenter = null;
          marbleBody.body.linearDamping =
              _currentLevel?.marbleLinearDamping ?? MarbleBody.normalDamping * 2;
          marbleBody.body.applyLinearImpulse(_tilt.gravity * 0.3);
        }
      } else {
        // Snap when marble reaches the center of a magnetic tile.
        final gx = (pos.x / 2).round();
        final gy = (pos.y / 2).round();
        final tileCenter = Vector2(gx * 2.0, gy * 2.0);
        if (_magneticTiles.contains('$gx,$gy') &&
            (pos - tileCenter).length < 1.5) {
          _isMarbleLocked = true;
          _lockedTileCenter = tileCenter;
          marbleBody.body.linearDamping = 20.0;
          marbleBody.body.linearVelocity.setZero();
        }
      }
    }

    // Interference mode: check bridge activation and refill charges.
    if (_useInterference) {
      final wfA = _isoWorld!.waveField;
      final wfB = _isoWorld!.waveFieldB;
      if (wfA != null && wfB != null) {
        for (final bridge in _isoWorld!.bridgeTiles) {
          final hA = wfA.heightAt(bridge.gx, bridge.gy).abs();
          final hB = wfB.heightAt(bridge.gx, bridge.gy).abs();
          if (hA > 0.8 && hB > 0.8) {
            bridge.activate();
          }
        }
      }
      if (_interferenceCharges < _maxCharges) {
        _chargeRefillTimer += dt;
        while (_chargeRefillTimer >= _chargeRefillTime &&
            _interferenceCharges < _maxCharges) {
          _chargeRefillTimer -= _chargeRefillTime;
          _interferenceCharges++;
        }
      }
    }

    // Crumbling tiles: trigger when marble is on them, remove when timer expires.
    if (_crumblingTiles.isNotEmpty) {
      final mgx = (pos.x / 2).round();
      final mgy = (pos.y / 2).round();
      final key = '$mgx,$mgy';
      final ct = _crumblingTileMap[key];
      if (ct != null && ct.state == CrumbleState.idle) {
        ct.trigger();
      }
      // Check all triggered tiles for expiration.
      for (int i = _crumblingTiles.length - 1; i >= 0; i--) {
        final c = _crumblingTiles[i];
        if (c.update(dt)) {
          // Tile has fallen — remove from island and render lists.
          _islandTiles.remove(c.key);
          _tileHeights.remove(c.key);
          _crumblingTileMap.remove(c.key);
        }
      }
    }

    // Floor 0 wave field demo: excite random wave path tiles periodically.
    if (_waveTileKeys != null && _waveTileKeys!.isNotEmpty) {
      final wfDemo = _isoWorld?.waveField;
      if (wfDemo != null) {
        _waveExciteTimer += dt;
        if (_waveExciteTimer >= 0.5) {
          _waveExciteTimer -= 0.5;
          final keys = _waveTileKeys!.toList();
          final rk = keys[Random().nextInt(keys.length)];
          final comma = rk.indexOf(',');
          final egx = int.parse(rk.substring(0, comma));
          final egy = int.parse(rk.substring(comma + 1));
          wfDemo.excite(egx, egy, -120.0);
        }
      }
    }

    // Descent hole detection: play fall-into-hole animation, then enter encounter.
    for (int i = 0; i < _descentHoleTiles.length; i++) {
      if (_descentHoleTiles[i].inRange(pos)) {
        renderer.startFall(Vector2.zero()); // fall straight down (hole)
        _pendingDescentHole = _holeData[i];
        _setPhase(GamePhase.descending);
        return;
      }
    }

    // Hold-to-charge: continuously deepen the dip while the finger is held.
    final held = _heldTapGrid;
    if (held != null && wf != null) {
      _heldDuration += dt;
      final rate = (60.0 + _heldDuration * 150.0).clamp(60.0, 280.0);
      wf.excite(held.x.round(), held.y.round(), -rate * dt);
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    // 3-sync ability activation — takes priority over all other tap logic.
    if (_phase == GamePhase.playing || _phase == GamePhase.encounter) {
      if (synergy.tryActivate()) {
        final school = synergy.activeSchool!;
        switch (school) {
          case RelicSchool.wave:
            _activateWaveShockwave();
          case RelicSchool.steel:
            _activateSteelCharge();
          case RelicSchool.ghost:
            _activateGhostPhase();
          case RelicSchool.nature:
            _activateNatureVines();
          case RelicSchool.legendary:
            break;
        }
        return; // consume the tap
      }
    }

    // Encounter-mode tap: activate steel marble or remove a tile with chisel.
    if (_phase == GamePhase.encounter) {
      if (_hasRelic(RelicType.tileChisel) && _chiselCharges > 0) {
        final camOffset = _isoWorld!.cameraOffset;
        final wx = event.localPosition.x - camOffset.x;
        final wy = event.localPosition.y - camOffset.y;
        final grid = screenToGrid(wx, wy);
        final gx = grid.x.round();
        final gy = grid.y.round();
        final key = '$gx,$gy';
        if (_islandTiles.contains(key)) {
          _islandTiles.remove(key);
          _isoWorld!.floors.removeWhere(
              (f) => f.gx.round() == gx && f.gy.round() == gy);
          _chiselCharges--;
        }
      }
      return;
    }

    if (_phase != GamePhase.playing) return;
    if (_useGyroscope) return; // tilt-only level — no tapping
    final wf = _isoWorld?.waveField;
    if (wf == null) return;

    final camOffset = _isoWorld!.cameraOffset;
    final wx = event.localPosition.x - camOffset.x;
    final wy = event.localPosition.y - camOffset.y;
    final grid = screenToGrid(wx, wy);

    // Interference mode: each tap fires a wave pulse costing one charge.
    // Pulses alternate between field A and field B so two distinct wave
    // fronts can be timed to create constructive interference at a bridge.
    if (_useInterference) {
      if (_interferenceCharges <= 0) return; // no charges left
      final gx = grid.x.round();
      final gy = grid.y.round();
      if (_interferenceNextTap == 0) {
        wf.excite(gx, gy, -1000.0);
        _interferenceNextTap = 1;
      } else {
        (_isoWorld!.waveFieldB ?? wf).excite(gx, gy, -1000.0);
        _interferenceNextTap = 0;
      }
      _interferenceCharges--;
      return;
    }

    _heldTapGrid  = grid;
    _heldDuration = 0;

    // Small immediate dip so feedback is instant.
    wf.excite(grid.x.round(), grid.y.round(), -60.0 * _waveExciteMultiplier);
  }

  @override
  void onTapUp(TapUpEvent event) => _releaseTap();

  @override
  void onTapCancel(TapCancelEvent event) => _releaseTap();

  void _releaseTap() {
    if (_useInterference) return; // sources are persistent; release does nothing
    final grid = _heldTapGrid;
    _heldTapGrid  = null;
    _heldDuration = 0;
    if (grid == null || _phase != GamePhase.playing) return;

    final wf = _isoWorld?.waveField;
    if (wf == null) return;

    // Hold-to-charge burst.
    final charge = (_heldDuration * 1.5).clamp(0.0, 1.0);
    wf.excite(grid.x.round(), grid.y.round(),
        (-80.0 - charge * 200.0) * _waveExciteMultiplier);
  }

  /// Nearest-neighbour gz lookup: if the tile doesn't exist, walk outward in
  /// y then x to find the closest tile. Prevents spurious lateral forces at
  /// ramp edges where void neighbours would otherwise default to gz=0.
  double _gzNearest(int x, int y) {
    final v = _tileHeights['$x,$y'];
    if (v != null) return v;
    for (int d = 1; d <= 3; d++) {
      final a = _tileHeights['$x,${y - d}'];
      if (a != null) return a;
      final b = _tileHeights['$x,${y + d}'];
      if (b != null) return b;
    }
    for (int d = 1; d <= 3; d++) {
      final a = _tileHeights['${x - d},$y'];
      if (a != null) return a;
      final b = _tileHeights['${x + d},$y'];
      if (b != null) return b;
    }
    return 0.0;
  }

  /// Bilinear interpolation of static gz at an arbitrary grid position,
  /// using nearest-neighbour fallback so ramp edge gradients stay correct.
  double _bilinearGz(double fgx, double fgy) {
    final x0 = fgx.floor(), x1 = x0 + 1;
    final y0 = fgy.floor(), y1 = y0 + 1;
    final fx = fgx - x0, fy = fgy - y0;
    return _gzNearest(x0, y0) * (1 - fx) * (1 - fy)
         + _gzNearest(x1, y0) * fx       * (1 - fy)
         + _gzNearest(x0, y1) * (1 - fx) * fy
         + _gzNearest(x1, y1) * fx       * fy;
  }

  /// Returns true if the marble is over a valid island tile.
  ///
  /// Checks all tiles whose centre is within 0.6 grid units of the marble.
  /// This gives a small grace zone at tile edges (prevents cheap deaths on
  /// narrow corridors) while still detecting interior holes (where no valid
  /// tile is within range).
  bool _marbleOnIsland(Vector2 pos) {
    final fx = pos.x / 2;
    final fy = pos.y / 2;
    const r = 0.6; // tile half-size (0.5) + small grace (0.1)
    final gx0 = (fx - r).ceil();
    final gx1 = (fx + r).floor();
    final gy0 = (fy - r).ceil();
    final gy1 = (fy + r).floor();
    for (int gx = gx0; gx <= gx1; gx++) {
      for (int gy = gy0; gy <= gy1; gy++) {
        final key = '$gx,$gy';
        if (_islandTiles.contains(key)) return true;
        final bridge = _bridgeTileMap[key];
        if (bridge != null && bridge.isActive) return true;
      }
    }
    return false;
  }

  void _tickFalling(double dt) {
    // Death fall: show run-over overlay after a 1s delay.
    if (_deathTimer > 0) {
      _deathTimer -= dt;
      if (_deathTimer <= 0) {
        _deathTimer = 0;
        _setPhase(GamePhase.lost);
      }
      return;
    }

    // Once lost, just let the animation play — don't trigger level complete.
    if (_phase == GamePhase.lost) return;

    // Descent fall: when animation completes, advance to next floor.
    if (_isoWorld?.marble?.state == MarbleState.done) {
      _setPhase(GamePhase.complete);
      onLevelComplete?.call(_elapsedTime, _starsForTime(_elapsedTime));
    }
  }

  // ── Encounter system ────────────────────────────────────────────────────────

  void _enterEncounter(DescentHole hole) {
    _activeEncounter = hole;

    final enc = generateEncounter(0, hole.encounterSeed, hole.reward!);

    // Swap tile set and floor visuals.
    _islandTiles = enc.tiles;
    _tileHeights = {};
    _isoWorld!.tileHeights = {};
    _isoWorld!.floors.clear();
    for (final key in enc.tiles) {
      final comma = key.indexOf(',');
      final gx = int.parse(key.substring(0, comma)).toDouble();
      final gy = int.parse(key.substring(comma + 1)).toDouble();
      _isoWorld!.floors.add(FloorTile(gx, gy, 0.0, false));
    }
    _isoWorld!.floors.sort((a, b) => a.depth.compareTo(b.depth));

    // Exit tile — descent hole at the right edge (consistent with floor holes).
    final exitGx = enc.exitPosition.x / 2;
    final exitGy = enc.exitPosition.y / 2;
    _encounterExitHole = DescentHoleTile(exitGx, exitGy);
    _isoWorld!.goal = null;
    _goalWorldPos = null;
    // Remove the floor tile under the exit hole so the void shows through.
    _isoWorld!.floors.removeWhere(
        (f) => f.gx.round() == exitGx.round() && f.gy.round() == exitGy.round());
    // Add descent hole visual marker.
    _isoWorld!.descentGoalTiles.add(GoalTile(
      wx: enc.exitPosition.x,
      wy: enc.exitPosition.y,
      isHole: true,
    ));

    // Teleport marble to arena entry.
    _marbleBody!.body.setTransform(enc.marbleEntry.clone(), 0);
    _marbleBody!.body.linearVelocity.setZero();
    _isoWorld!.marble?.resetState();

    // Spawn enemies.
    _isoWorld!.enemyRenderers.clear();
    for (final spawn in enc.enemies) {
      final body = EnemyBody(spawn.gridPos, spawn.type);
      add(body);
      _enemyBodies.add(body);
      final ai = EnemyAI(body, spawn.type);
      if (spawn.type == EnemyType.anchor) {
        ai.anchorTarget = enc.exitPosition.clone();
      }
      _enemyAIs.add(ai);
      _isoWorld!.enemyRenderers.add(EnemyRenderer(body, spawn.type));
    }

    // Hide descent holes during encounter.
    _isoWorld!.descentGoalTiles.clear();

    // Re-zero tilt from the device's current resting angle.
    _tilt.recalibrate();
    // Entry animation: marble drops from above, then encounter starts.
    _isoWorld!.marble?.enterFromAbove(350.0);
    _countdown = 1.5;
    _postCountdownPhase = GamePhase.encounter;
    _setPhase(GamePhase.countdown);
  }

  // ── 3-sync ability methods ──────────────────────────────────────────────────

  void _activateWaveShockwave() {
    final mPos = _marbleBody?.body.position;
    if (mPos == null) return;
    for (final enemy in _enemyBodies) {
      if (!enemy.isAlive) continue;
      final diff = enemy.worldPosition - mPos;
      final dist = diff.length;
      if (dist > 0.1 && dist < 20.0) {
        enemy.body.applyLinearImpulse(
            diff.normalized() * (25.0 / (1 + dist * 0.2)));
      }
    }
    _abilityTimer = 2.0;
    _activeAbilityEffect = RelicSchool.wave;
  }

  void _activateSteelCharge() {
    final vel = _marbleBody?.body.linearVelocity;
    if (vel == null) return;
    if (vel.length < 0.5) {
      final gravity = _marbleBody!.body.world.gravity;
      if (gravity.length > 0.1) {
        _marbleBody!.body.applyLinearImpulse(gravity.normalized() * 15.0);
      }
    } else {
      _marbleBody!.body.linearVelocity = vel.normalized() * 20.0;
    }
    _abilityTimer = 2.0;
    _activeAbilityEffect = RelicSchool.steel;
  }

  void _activateGhostPhase() {
    _abilityTimer = 3.0;
    _activeAbilityEffect = RelicSchool.ghost;
    _setMarbleCollision(false);
  }

  void _activateNatureVines() {
    _abilityTimer = 5.0;
    _activeAbilityEffect = RelicSchool.nature;
    for (final enemy in _enemyBodies) {
      if (enemy.isAlive) {
        enemy.body.linearDamping = 10.0;
      }
    }
  }

  void _setMarbleCollision(bool enabled) {
    final body = _marbleBody?.body;
    if (body == null) return;
    for (final fixture in body.fixtures) {
      fixture.setSensor(!enabled);
    }
  }

  void _deactivateAbilityEffect() {
    switch (_activeAbilityEffect) {
      case RelicSchool.wave:
        for (final enemy in _enemyBodies) {
          if (enemy.isAlive) {
            enemy.body.linearDamping = _defaultDampingForEnemy(enemy.enemyType);
          }
        }
      case RelicSchool.ghost:
        _setMarbleCollision(true);
      case RelicSchool.nature:
        for (final enemy in _enemyBodies) {
          if (enemy.isAlive) {
            enemy.body.linearDamping = _defaultDampingForEnemy(enemy.enemyType);
          }
        }
      default:
        break;
    }
    _activeAbilityEffect = null;
  }

  double _defaultDampingForEnemy(EnemyType type) {
    return switch (type) {
      EnemyType.sentinel => 1.5,
      EnemyType.specter => 0.8,
      EnemyType.orbiter => 0.6,
      EnemyType.anchor => 3.0,
    };
  }

  bool get isAbilityActive => _activeAbilityEffect != null;
  RelicSchool? get activeAbilityEffect => _activeAbilityEffect;

  void _tickEncounter(double dt) {
    final marbleBody = _marbleBody;
    if (marbleBody == null) return;
    final pos = marbleBody.worldPosition;

    // Ghost 2-sync: decay tracking-lost timer.
    if (_ghostTrackingLostTimer > 0) _ghostTrackingLostTimer -= dt;

    // Determine target position for enemy AI (ghost 2-sync feeds a stale pos).
    final targetPos = (_ghostTrackingLostTimer > 0 && _lastMarblePosBeforeHit != null)
        ? _lastMarblePosBeforeHit!
        : pos;

    // Update enemy AIs.
    for (final ai in _enemyAIs) {
      ai.update(dt, targetPos);
    }

    // Wave 2-sync: wave slope force pushes enemies.
    final wf = _isoWorld?.waveField;
    if (synergy.hasTwoSync(RelicSchool.wave) && wf != null) {
      for (final enemy in _enemyBodies) {
        if (!enemy.isAlive) continue;
        final force = wf.slopeForce(enemy.worldPosition.x, enemy.worldPosition.y);
        if (force.length > 0.1) {
          enemy.body.applyForce(force * 2.0);
        }
      }
    }

    // Steel 2-sync: wall bounces push nearby enemies.
    if (synergy.hasTwoSync(RelicSchool.steel) && marbleBody.wallBounced) {
      final mPos = marbleBody.body.position;
      for (final enemy in _enemyBodies) {
        if (!enemy.isAlive) continue;
        final dist = (enemy.worldPosition - mPos).length;
        if (dist < 4.0) {
          final pushDir = (enemy.worldPosition - mPos).normalized();
          enemy.body.applyLinearImpulse(pushDir * 5.0);
        }
      }
      marbleBody.wallBounced = false;
    }

    // Ghost 2-sync: detect marble-enemy contact — enemies lose tracking.
    if (synergy.hasTwoSync(RelicSchool.ghost)) {
      for (final enemy in _enemyBodies) {
        if (!enemy.isAlive) continue;
        final dist = (enemy.worldPosition - pos).length;
        if (dist < marbleRadius + 0.55 + 0.3) {
          _ghostTrackingLostTimer = 1.5;
          _lastMarblePosBeforeHit = pos.clone();
          break;
        }
      }
    }

    // Nature 2-sync: mark tiles the marble crosses, slow enemies on those tiles.
    if (synergy.hasTwoSync(RelicSchool.nature)) {
      final mgx = (pos.x / 2).round();
      final mgy = (pos.y / 2).round();
      _slowedTiles['$mgx,$mgy'] = 2.0;

      // Decay timers.
      _slowedTiles.removeWhere((_, t) => t <= 0);
      for (final key in _slowedTiles.keys.toList()) {
        _slowedTiles[key] = _slowedTiles[key]! - dt;
      }

      // Slow enemies on marked tiles.
      for (final enemy in _enemyBodies) {
        if (!enemy.isAlive) continue;
        final egx = (enemy.worldPosition.x / 2).round();
        final egy = (enemy.worldPosition.y / 2).round();
        if (_slowedTiles.containsKey('$egx,$egy')) {
          enemy.body.linearVelocity = enemy.body.linearVelocity * 0.95;
        }
      }
    }

    // Enemy off-arena detection.
    for (int i = _enemyBodies.length - 1; i >= 0; i--) {
      final enemy = _enemyBodies[i];
      if (!enemy.isAlive) continue;
      final epos = enemy.worldPosition;
      final egx = (epos.x / 2).round();
      final egy = (epos.y / 2).round();
      if (!_islandTiles.contains('$egx,$egy')) {
        enemy.isAlive = false;
        remove(enemy);
        _enemyBodies.removeAt(i);
        _enemyAIs.removeAt(i);
        _isoWorld!.enemyRenderers.removeAt(i);
      }
    }

    // Steel charge (3-sync): knockback enemies on contact while active.
    if (_activeAbilityEffect == RelicSchool.steel) {
      for (final enemy in _enemyBodies) {
        if (!enemy.isAlive) continue;
        final diff = enemy.worldPosition - pos;
        if (diff.length < marbleRadius + 0.55 + 0.3) {
          enemy.body.applyLinearImpulse(diff.normalized() * 28.0);
        }
      }
    }

    // Marble off-arena → fall animation, then run ends.
    if (!_marbleOnIsland(pos)) {
      _isoWorld?.marble?.startFall(_marbleBody!.body.linearVelocity.clone());
      _deathTimer = 1.0;
      _setPhase(GamePhase.falling);
      return;
    }

    // Marble reached exit descent hole → fall animation, then encounter cleared.
    if (_encounterExitHole != null && _encounterExitHole!.inRange(pos)) {
      final renderer = _isoWorld!.marble;
      if (renderer != null && renderer.state == MarbleState.rolling) {
        renderer.startFall(Vector2.zero()); // fall straight down (hole)
        _setPhase(GamePhase.descending);
        // Store encounter hole so _tickDescending can fire onEncounterCleared.
        _pendingDescentHole = _activeEncounter;
      }
    }
  }

  /// Load a roguelike floor (level data + descent holes).
  Future<void> loadRogueFloor(RogueFloorResult result) async {
    if (_isoWorld == null) {
      _pendingRogueFloor = result;
      return;
    }
    _clearLevel();
    _tilt.recalibrate();
    await _buildLevel(result.levelData);
    _buildDescentHoleTiles(result.descentHoles);
    _isoWorld!.marble?.enterFromAbove(400.0);
    _countdown = 1.8;
    _postCountdownPhase = GamePhase.playing;
    _elapsedTime = 0;
    _setPhase(GamePhase.countdown);
  }

  void _buildDescentHoleTiles(List<DescentHole> holes) {
    _descentHoleTiles.clear();
    _holeData.clear();
    _isoWorld!.descentGoalTiles.clear();
    for (final hole in holes) {
      _descentHoleTiles.add(DescentHoleTile(hole.gx.toDouble(), hole.gy.toDouble()));
      _holeData.add(hole);
      // Remove the floor tile so the opening renders as a hollow void.
      _isoWorld!.floors.removeWhere(
          (f) => f.gx.round() == hole.gx && f.gy.round() == hole.gy);
      // Visual: reuse GoalTile(isHole:true) — cyan ring at the correct height.
      _isoWorld!.descentGoalTiles.add(GoalTile(
        wx: hole.gx * 2.0,
        wy: hole.gy * 2.0,
        gz: _tileHeights['${hole.gx},${hole.gy}'] ?? 0.0,
        isHole: true,
      ));
    }
  }

  int _starsForTime(double seconds) {
    final par = _currentLevel?.parTimeSeconds ?? 60;
    if (seconds <= par) return 3;
    if (seconds <= par * 1.5) return 2;
    return 1;
  }

  void _setPhase(GamePhase p) {
    _phase = p;
    onPhaseChange?.call(p);
  }

  // ── Level loading ──────────────────────────────────────────────────────────

  Future<void> loadLevelData(LevelData data) async {
    if (_isoWorld == null) {
      _pendingLevel = data;
      return;
    }
    _currentLevel = data;
    _clearLevel();
    await _buildLevel(data);
    _countdown = 3.0;
    _elapsedTime = 0;
    _setPhase(GamePhase.countdown);
  }

  void _clearLevel() {
    if (_marbleBody != null) {
      remove(_marbleBody!);
      _marbleBody = null;
    }
    _islandTiles         = {};
    _tileHeights         = {};
    _heldTapGrid         = null;
    _heldDuration        = 0;
    _useGyroscope         = false;
    _useInterference      = false;
    _interferenceNextTap  = 0;
    _magneticTiles        = {};
    _isMarbleLocked       = false;
    _lockedTileCenter     = null;
    _tapCooldown          = 0.0;
    _interferenceCharges = _maxCharges;
    _interferenceNextTap = 0;
    _chargeRefillTimer   = 0;
    _bridgeTileMap       = {};
    _rampForce           = _baseRampForce;
    _waveExciteMultiplier = 1.0;
    _marbleSpawnPos      = null;
    _goalWorldPos        = null;
    _isoWorld!.floors.clear();
    _isoWorld!.bridgeTiles.clear();
    _isoWorld!.crumblingTiles.clear();
    _crumblingTiles.clear();
    _crumblingTileMap.clear();
    _waveTileKeys = null;
    _waveExciteTimer = 0;
    _isoWorld!.tileHeights = {};
    _isoWorld!.goal      = null;
    _isoWorld!.marble    = null;
    _isoWorld!.waveField  = null;
    _isoWorld!.waveFieldB = null;
    _isoWorld!._cameraInitialized = false;
    // Encounter cleanup.
    for (final e in _enemyBodies) {
      if (e.isAlive) remove(e);
    }
    _enemyBodies.clear();
    _enemyAIs.clear();
    _isoWorld!.enemyRenderers.clear();
    _descentHoleTiles.clear();
    _holeData.clear();
    _isoWorld!.descentGoalTiles.clear();
    _activeEncounter      = null;
    _encounterExitHole    = null;
    // 3-sync ability cleanup.
    if (_activeAbilityEffect == RelicSchool.ghost) {
      _setMarbleCollision(true);
    }
    _abilityTimer         = 0.0;
    _activeAbilityEffect  = null;
    _postCountdownPhase   = GamePhase.playing;
    _pendingDescentHole   = null;
    // 2-sync passive effect cleanup.
    _ghostTrackingLostTimer = 0.0;
    _lastMarblePosBeforeHit = null;
    _slowedTiles.clear();
  }

  Future<void> _buildLevel(LevelData data) async {
    _islandTiles   = data.customTiles ??
        _generateIslandTiles(data.islandSeed, data.marbleStart, data.goalPosition);
    _tileHeights   = data.tileHeights   ?? {};
    _magneticTiles = data.magneticTiles ?? {};
    _useGyroscope  = data.useGyroscope;          // must be set before tile loop
    _isoWorld!.tileHeights = _tileHeights;

    // Build floor tiles from island set.
    for (final key in _islandTiles) {
      final comma = key.indexOf(',');
      final gxi = int.parse(key.substring(0, comma));
      final gyi = int.parse(key.substring(comma + 1));
      final gz  = _tileHeights[key] ?? 0.0;
      // Ramp: any cardinal neighbor exists in tileHeights with a different gz.
      final isRamp = _tileHeights.isNotEmpty && [
        '${gxi + 1},$gyi', '${gxi - 1},$gyi',
        '$gxi,${gyi + 1}', '$gxi,${gyi - 1}',
      ].any((k) {
        final ngz = _tileHeights[k];
        return ngz != null && (ngz - gz).abs() > 0.01;
      });
      _isoWorld!.floors.add(FloorTile(gxi.toDouble(), gyi.toDouble(), gz, isRamp));
    }
    // Depth-sort so tiles at different gz levels render correctly.
    _isoWorld!.floors.sort((a, b) => a.depth.compareTo(b.depth));

    // Build crumbling tiles — replace the corresponding floor tiles with
    // amber-tinted visuals that fall away when the marble rolls over them.
    if (data.crumblingTiles != null) {
      for (final ctd in data.crumblingTiles!) {
        final ct = CrumblingTile(ctd.gx.toDouble(), ctd.gy.toDouble(), ctd.gz);
        _crumblingTiles.add(ct);
        _crumblingTileMap[ct.key] = ct;
        _isoWorld!.crumblingTiles.add(ct);
        // Remove the regular floor tile at this position so only the crumbling
        // version renders.
        _isoWorld!.floors.removeWhere(
            (f) => f.gx.round() == ctd.gx && f.gy.round() == ctd.gy);
      }
    }

    // Goal — sentinel (-999) means no goal tile (roguelike floors use exit
    // descent holes instead).
    if (data.goalPosition.x > -900) {
      final goalGxI = (data.goalPosition.x / 2).round();
      final goalGyI = (data.goalPosition.y / 2).round();
      _isoWorld!.goal = GoalTile(
          wx: data.goalPosition.x,
          wy: data.goalPosition.y,
          gz: _tileHeights['$goalGxI,$goalGyI'] ?? 0.0,
          isHole: _useGyroscope);
      _goalWorldPos = data.goalPosition.clone();
      // On gyro floors the goal is a hollow pit — remove its floor tile so
      // adjacent tiles frame the opening naturally (same as descent holes).
      if (_useGyroscope) {
        final goalGx = (data.goalPosition.x / 2).round();
        final goalGy = (data.goalPosition.y / 2).round();
        _isoWorld!.floors.removeWhere(
            (f) => f.gx.round() == goalGx && f.gy.round() == goalGy);
      }
    } else {
      _isoWorld!.goal = null;
      _goalWorldPos = null;
    }

    // Marble
    final marble = MarbleBody(data.marbleStart.clone());
    await add(marble);
    _marbleBody = marble;
    _marbleSpawnPos = data.marbleStart.clone();
    _isoWorld!.marble = MarbleRenderer(marble);
    if (data.marbleLinearDamping != null) {
      marble.body.linearDamping = data.marbleLinearDamping!;
    }
    // Grip relic: increase damping so marble decelerates faster.
    if (_hasRelic(RelicType.groovedShell)) {
      marble.body.linearDamping = (marble.body.linearDamping * 1.5).clamp(0.0, 20.0);
    }

    // Relic-derived per-level constants.
    _rampForce = _hasRelic(RelicType.denseCore) ? _baseRampForce * 0.5 : _baseRampForce;
    _waveExciteMultiplier = _hasRelic(RelicType.resonantSkin) ? 1.5 : 1.0;

    // Store Floor 0 wave tile keys for demo excitation pulses.
    _waveTileKeys = data.waveTileKeys;

    // Wave field — hand-crafted levels always get waves; gyro levels only if
    // the player has collected Wave-school relics (synergy unlocks the field).
    // Floor 0 always gets a wave field if wave tile keys are present.
    final bool createWaveField = !data.useGyroscope ||
        synergy.schoolCount(RelicSchool.wave) > 0 ||
        data.waveTileKeys != null;
    if (createWaveField) {
      if (data.useInterference) {
        // Include bridge tiles in the wave field so pulses can propagate
        // through the gap — otherwise heightAt() always returns 0 there.
        final allTiles = {..._islandTiles, ...?data.bridgeTiles};
        _isoWorld!.waveField  = WaveField(allTiles, k: 80.0, damp: 0.6);
        _isoWorld!.waveFieldB = WaveField(allTiles, k: 80.0, damp: 0.6);
      } else {
        _isoWorld!.waveField = WaveField(_islandTiles);
      }
    } else {
      _isoWorld!.waveField  = null;
      _isoWorld!.waveFieldB = null;
    }
    _useInterference = data.useInterference;

    // Interference mode: build bridge tile objects.
    if (data.useInterference && data.bridgeTiles != null) {
      for (final key in data.bridgeTiles!) {
        final comma = key.indexOf(',');
        final gx = int.parse(key.substring(0, comma));
        final gy = int.parse(key.substring(comma + 1));
        final bridge = BridgeTile(gx, gy);
        _bridgeTileMap[key] = bridge;
        _isoWorld!.bridgeTiles.add(bridge);
      }
    }

    // Snap camera to marble spawn (account for starting gz so camera frames correctly).
    final p = data.marbleStart;
    final startGz = _tileHeights['${(p.x / 2).round()},${(p.y / 2).round()}'] ?? 0.0;
    _isoWorld!.cameraTarget = isoToScreen(p.x / 2, p.y / 2, startGz);
  }

  void restartLevel() {
    if (_currentLevel != null) loadLevelData(_currentLevel!);
  }

  void returnToMenu() {
    _clearLevel();
    _setPhase(GamePhase.menu);
  }

  String get countdownText {
    if (_phase != GamePhase.countdown) return '';
    // Entry animations (floor descent / encounter entry) — no countdown text.
    if (_postCountdownPhase != GamePhase.playing) return '';
    final n = _countdown.ceil();
    return n > 0 ? '$n' : 'GO';
  }

  String get hintText =>
      _failCount >= 3 ? (_currentLevel?.hint ?? '') : '';
}

// ── Procedural island generation ──────────────────────────────────────────────

/// Generates an irregular island of grid-space tile positions using a
/// Orbfall-inspired polar boundary: r(θ) = baseR + Σ aᵢ·sin(fᵢ·θ + φᵢ).
/// Prime-numbered frequencies give aperiodic, organic shapes.
Set<String> _generateIslandTiles(
    int seed, Vector2 marbleStart, Vector2 goalPos) {
  final rng = Random(seed);
  const baseR = 14.0;
  const freqs = [2.0, 3.0, 5.0, 7.0, 11.0];
  final amps = List.generate(freqs.length, (_) => rng.nextDouble() * 3.0 + 1.5);
  final phases =
      List.generate(freqs.length, (_) => rng.nextDouble() * 2 * pi);

  final tiles = <String>{};
  const bound = 21;

  for (int gx = -bound; gx <= bound; gx++) {
    for (int gy = -bound; gy <= bound; gy++) {
      final dist = sqrt(gx * gx + gy * gy);
      if (dist == 0) {
        tiles.add('0,0');
        continue;
      }
      final angle = atan2(gy.toDouble(), gx.toDouble());
      double r = baseR;
      for (int i = 0; i < freqs.length; i++) {
        r += amps[i] * sin(freqs[i] * angle + phases[i]);
      }
      // Clamp keeps a guaranteed solid core and prevents huge spurs.
      r = r.clamp(9.0, baseR + 5.0);
      if (dist <= r) tiles.add('$gx,$gy');
    }
  }

  // Always include a filled disc around marble start and goal so they're
  // reachable regardless of the random boundary shape.
  _forceDisc(tiles, marbleStart, 2);
  _forceDisc(tiles, goalPos, 2);

  return tiles;
}

void _forceDisc(Set<String> tiles, Vector2 worldPos, int radius) {
  final cx = (worldPos.x / 2).round();
  final cy = (worldPos.y / 2).round();
  for (int dx = -radius; dx <= radius; dx++) {
    for (int dy = -radius; dy <= radius; dy++) {
      if (sqrt(dx * dx + dy * dy) <= radius) {
        tiles.add('${cx + dx},${cy + dy}');
      }
    }
  }
}
