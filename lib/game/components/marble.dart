import 'package:flutter/painting.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

// Marble physics radius in Forge2D world units
const double marbleRadius = 0.6;

// Marble visual radius in screen pixels
const double _screenRadius = 21.12; // marbleRadius * tileW/2 * 0.55

/// Forge2D dynamic body for the marble. Visual rendering via [MarbleRenderer].
class MarbleBody extends BodyComponent with ContactCallbacks {
  final Vector2 startPosition;

  /// Set to true when the marble bounces off a static body (wall).
  /// Consumed by the game each frame for Steel 2-sync.
  bool wallBounced = false;

  MarbleBody(this.startPosition);

  static const double normalDamping = 0.15;

  @override
  Body createBody() {
    final bodyDef = BodyDef()
      ..type = BodyType.dynamic
      ..position = startPosition.clone()
      ..linearDamping = normalDamping * 2; // 0.30 — slides freely, builds momentum

    final shape = CircleShape()..radius = marbleRadius;

    final fixtureDef = FixtureDef(shape)
      ..density = 3.0  // heavier marble — more inertia, slower to accelerate
      ..friction = 0.25
      ..restitution = 0.05;

    return world.createBody(bodyDef)..createFixture(fixtureDef);
  }

  @override
  void render(Canvas canvas) {
    // Visual rendering handled by MarbleRenderer — nothing here.
  }

  @override
  void beginContact(Object other, Contact contact) {
    // Detect wall bounces: any contact with a static body counts.
    final otherBody = contact.bodyA == body ? contact.bodyB : contact.bodyA;
    if (otherBody.bodyType == BodyType.static) {
      wallBounced = true;
    }
  }

  Vector2 get worldPosition => body.position;
  Vector2 get linearVelocity => body.linearVelocity;
}

enum MarbleState { rolling, falling, done }

/// Visual renderer for the marble. Managed by IsoWorld.
class MarbleRenderer {
  final MarbleBody _physics;

  MarbleState state = MarbleState.rolling;
  double _elapsed = 0; // seconds since fall started
  // Screen-space velocity (px/s) at the moment of leaving the edge.
  Vector2 _fallScreenVel = Vector2.zero();
  // True when falling into a hole (vertical drop, no lateral velocity).
  bool _isHoleFall = false;

  // Air-launch — visual only, independent of Forge2D physics.
  double _airZ  = 0.0; // screen-px above ground (positive = higher on screen)
  double _airVz = 0.0; // px/s upward

  /// Static platform height (gz) at the marble's current position.
  /// Set each frame by the game via bilinear interpolation of tileHeights.
  double staticGz = 0.0;

  bool get isAirborne => _airZ > 0.5;

  /// Launch the marble upward with [velocity] screen-px/s.
  void launch(double velocity) {
    if (state != MarbleState.rolling) return;
    _airVz = velocity;
  }

  static const double _fallDuration = 0.9;

  MarbleRenderer(this._physics);

  Vector2 get worldPos => _physics.worldPosition;

  double get depth {
    final pos = _physics.worldPosition;
    return isoDepth(pos.x / 2, pos.y / 2, staticGz + 0.5);
  }

  /// Depth accounting for the marble's current visual screen position.
  /// For edge falls: immediately lets the tile row render on top (-1.0 offset).
  /// For hole falls: no offset — tiles don't jump in front before the marble
  /// has visually sunk; they cover it naturally as it moves down on screen.
  double get visualDepth {
    if (state != MarbleState.falling) return depth;
    if (_isHoleFall) return depth; // no offset for vertical hole drops
    final t = _elapsed;
    const g = 900.0;
    final dy = _fallScreenVel.y * t + 0.5 * g * t * t;
    // dy < 0 = moving up on screen = further behind tiles (depth decreases).
    // dy > 0 = moving toward viewer = clamp to frozen depth.
    final delta = dy / (tileH / 2);
    return depth - 1.0 + (delta < 0 ? delta : 0);
  }

  Vector2 get _isoScreenPos {
    final pos = _physics.worldPosition;
    return isoToScreen(pos.x / 2, pos.y / 2, staticGz);
  }

  /// Drop the marble from above: sets _airZ to [height] screen-px above ground
  /// so it falls naturally under air physics while appearing to descend from
  /// the previous level. Call after resetState().
  void enterFromAbove(double height) {
    _airZ  = height;
    _airVz = 0;
  }

  /// Reset to rolling state (used when returning from an encounter).
  void resetState() {
    if (state != MarbleState.rolling) {
      _physics.body.setType(BodyType.dynamic);
    }
    state = MarbleState.rolling;
    _elapsed = 0;
    _airZ = 0;
    _airVz = 0;
    _isHoleFall = false;
    staticGz = 0;
  }

  /// Freeze physics and play the fall animation.
  /// Pass [worldVelocity] to carry the marble's momentum (edge fall), or
  /// [Vector2.zero()] to fall straight down (hole fall).
  void startFall(Vector2 worldVelocity) {
    if (state != MarbleState.rolling) return;
    state = MarbleState.falling;
    _elapsed = 0;
    _fallScreenVel = isoToScreen(worldVelocity.x / 2, worldVelocity.y / 2, 0);
    _isHoleFall = _fallScreenVel.length < 0.1;
    _physics.body.setType(BodyType.static);
  }

  /// Returns true when fall animation completes.
  bool update(double dt) {
    if (state == MarbleState.falling) {
      _elapsed += dt;
      if (_elapsed >= _fallDuration) {
        state = MarbleState.done;
        return true;
      }
    }

    // Air-launch physics — independent of fall state.
    if (_airZ > 0 || _airVz != 0) {
      const g = 600.0; // screen-space gravity px/s²
      _airVz -= g * dt;
      _airZ  += _airVz * dt;
      if (_airZ < 0) {
        _airZ  = 0;
        _airVz = -_airVz * 0.35; // bounce: retain 35 % of energy
        if (_airVz < 28) _airVz = 0; // stop micro-bounces
      }
    }

    return false;
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    if (state == MarbleState.done) return;

    final base = _isoScreenPos;
    double cx = base.x + cameraOffset.x;
    double cy = base.y + cameraOffset.y - _airZ; // airborne offset

    if (state == MarbleState.falling) {
      final t = _elapsed;
      // Projectile motion: carry velocity from edge/hole + gravity acceleration.
      const g = 900.0; // screen-space gravity, px/s²
      cx += _fallScreenVel.x * t;
      cy += _fallScreenVel.y * t + 0.5 * g * t * t;
    }

    final fallProgress = state == MarbleState.falling
        ? (_elapsed / _fallDuration).clamp(0.0, 1.0)
        : 0.0;

    final r = state == MarbleState.falling
        ? _screenRadius * (1.0 - fallProgress * 0.3)
        : _screenRadius;

    // 1. Shadow ellipse — stays on ground when airborne, fades during fall
    final shadowOpacity =
        state == MarbleState.falling ? ((1.0 - fallProgress) * 0x66).round() : 0x66;
    final shadowCy = cy + _airZ; // undo air offset so shadow stays on tile
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, shadowCy + tileH * 0.28),
        width: tileW * 0.35,
        height: tileH * 0.18,
      ),
      Paint()..color = Color.fromARGB(shadowOpacity, 0, 0, 0),
    );

    // 2. Marble body — radial gradient (sphere illusion)
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 0.9,
          colors: [Color(0xFFE8E8E8), Color(0xFF9E9E9E), Color(0xFF616161)],
          stops: [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    // 3. Specular highlight — sells the glass marble look
    canvas.drawCircle(
      Offset(cx - r * 0.3, cy - r * 0.35),
      r * 0.22,
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
  }
}
