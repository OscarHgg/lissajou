import 'dart:math';
import 'package:flutter/painting.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../../roguelike/encounter_data.dart';
import '../iso_utils.dart';

const double _enemyRadius = 0.55;
const double _enemyScreenR = 18.0;

/// Forge2D body for an enemy. Visual rendering is handled by [EnemyRenderer].
class EnemyBody extends BodyComponent {
  final Vector2 startGridPos;
  final EnemyType enemyType;

  bool isAlive = true;

  EnemyBody(this.startGridPos, this.enemyType);

  @override
  Body createBody() {
    final bodyDef = BodyDef()
      ..type = BodyType.dynamic
      ..position = Vector2(startGridPos.x * 2.0, startGridPos.y * 2.0)
      ..linearDamping = switch (enemyType) {
            EnemyType.sentinel => 1.5,
            EnemyType.specter => 0.8,
            EnemyType.orbiter => 0.6,
            EnemyType.anchor => 3.0,
          }
      ..fixedRotation = true;

    final shape = CircleShape()..radius = _enemyRadius;

    final fixtureDef = FixtureDef(shape)
      ..density = enemyType == EnemyType.anchor ? 8.0 : 1.0
      ..friction = 0.2
      ..restitution = 0.1;

    return world.createBody(bodyDef)..createFixture(fixtureDef);
  }

  @override
  void render(Canvas canvas) {
    // Visual handled by EnemyRenderer.
  }

  Vector2 get worldPosition => body.position;
}

/// AI logic for an enemy — applied each frame in the encounter tick.
class EnemyAI {
  final EnemyBody _body;
  final EnemyType type;

  final _rng = Random();
  double _timer = 0;
  double _nextTick;
  Vector2? anchorTarget;

  EnemyAI(this._body, this.type)
      : _nextTick = type == EnemyType.sentinel ? 0.08 : 0.0;

  void update(double dt, Vector2 marbleWorldPos) {
    if (!_body.isAlive) return;
    _timer += dt;
    if (_timer < _nextTick) return;
    _timer = 0;

    switch (type) {
      case EnemyType.sentinel:
        _nextTick = 0.08;
        final diff = marbleWorldPos - _body.worldPosition;
        final dist = diff.length;
        if (dist > 0.1) {
          _body.body.applyForce(diff.normalized() * (6.0 + dist.clamp(0, 10) * 0.2));
        }
        final vel = _body.body.linearVelocity;
        if (vel.length > 8.5) {
          _body.body.linearVelocity = vel.normalized() * 8.5;
        }

      case EnemyType.specter:
        _nextTick = 0.25 + _rng.nextDouble() * 0.4;
        final angle = _rng.nextDouble() * 2 * pi;
        var dir = Vector2(cos(angle), sin(angle));
        final toMarble = marbleWorldPos - _body.worldPosition;
        if (toMarble.length > 0.1) {
          dir += toMarble.normalized() * 0.5;
          dir.normalize();
        }
        _body.body.applyLinearImpulse(dir * 6.5);
        final vel = _body.body.linearVelocity;
        if (vel.length > 11.0) {
          _body.body.linearVelocity = vel.normalized() * 11.0;
        }

      case EnemyType.orbiter:
        _nextTick = 0.05;
        final toMarble = marbleWorldPos - _body.worldPosition;
        final dist = toMarble.length;
        const targetRadius = 4.5; // tighter orbit

        if (dist > 0.1) {
          final tangent = Vector2(-toMarble.y, toMarble.x).normalized();
          final radial = toMarble.normalized() * (dist - targetRadius) * 0.5;
          _body.body.applyForce(tangent * 5.0 + radial);
        }

        final oVel = _body.body.linearVelocity;
        if (oVel.length > 8.0) {
          _body.body.linearVelocity = oVel.normalized() * 8.0;
        }

      case EnemyType.anchor:
        _nextTick = 0.1;
        final target = anchorTarget ?? marbleWorldPos;
        final diff = target - _body.worldPosition;
        final aDist = diff.length;
        if (aDist > 0.5) {
          _body.body.applyForce(diff.normalized() * 3.5);
        }
        final aVel = _body.body.linearVelocity;
        if (aVel.length > 4.0) {
          _body.body.linearVelocity = aVel.normalized() * 4.0;
        }
    }
  }
}

/// Iso-space visual renderer for an enemy.
class EnemyRenderer {
  final EnemyBody physics;
  final EnemyType type;

  EnemyRenderer(this.physics, this.type);

  double get depth {
    final pos = physics.worldPosition;
    return isoDepth(pos.x / 2, pos.y / 2, 0.4);
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    if (!physics.isAlive) return;
    final pos = physics.worldPosition;
    final base = isoToScreen(pos.x / 2, pos.y / 2, 0.0);
    final cx = base.x + cameraOffset.x;
    final cy = base.y + cameraOffset.y;

    const r = _enemyScreenR;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + tileH * 0.28),
        width: tileW * 0.30,
        height: tileH * 0.15,
      ),
      Paint()..color = const Color(0x44000000),
    );

    switch (type) {
      case EnemyType.sentinel:
        // Sentinel — dark crimson sphere
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.4),
              radius: 0.9,
              colors: [Color(0xFFFF4040), Color(0xFFAA1010), Color(0xFF440808)],
              stops: [0.0, 0.5, 1.0],
            ).createShader(rect),
        );
        canvas.drawCircle(
          Offset(cx - r * 0.3, cy - r * 0.35),
          r * 0.18,
          Paint()..color = const Color(0x99FFAAAA),
        );

      case EnemyType.specter:
        // Specter — translucent purple ghost
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.4),
              radius: 0.9,
              colors: [Color(0xBBCC88FF), Color(0x88883ACC), Color(0x441A0A44)],
              stops: [0.0, 0.5, 1.0],
            ).createShader(rect),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = const Color(0x44CC88FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );

      case EnemyType.orbiter:
        // Orbiter — yellow sphere
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.4),
              radius: 0.9,
              colors: [Color(0xFFFFDD44), Color(0xFFCC9900), Color(0xFF665500)],
              stops: [0.0, 0.5, 1.0],
            ).createShader(rect),
        );
        canvas.drawCircle(
          Offset(cx - r * 0.3, cy - r * 0.35),
          r * 0.18,
          Paint()..color = const Color(0x99FFEEAA),
        );

      case EnemyType.anchor:
        // Anchor — blue, slightly larger
        final ar = r * 1.3;
        final aRect = Rect.fromCircle(center: Offset(cx, cy), radius: ar);
        canvas.drawCircle(
          Offset(cx, cy),
          ar,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.4),
              radius: 0.9,
              colors: [Color(0xFF44DDFF), Color(0xFF2288AA), Color(0xFF114455)],
              stops: [0.0, 0.5, 1.0],
            ).createShader(aRect),
        );
        canvas.drawCircle(
          Offset(cx - ar * 0.3, cy - ar * 0.35),
          ar * 0.18,
          Paint()..color = const Color(0x99AAEEFF),
        );
    }
  }
}
