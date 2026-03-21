import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

class _Particle {
  Vector2 position;
  Vector2 velocity;
  double opacity;

  _Particle({required this.position, required this.velocity, required this.opacity});
}

/// Goal tile — visual + proximity detection. No physics body.
///
/// [isHole] = true renders a dark pit with a downward chevron (gyroscope levels
/// where the marble literally falls through). False renders the standard teal
/// glow with an upward chevron.
class GoalTile {
  final double wx;
  final double wy;
  final bool isHole;
  /// Platform height — must match the gz of the floor tile at this position
  /// so the ring aligns correctly on elevated or ramped surfaces.
  final double gz;

  late final double _gx;
  late final double _gy;

  double _time = 0;
  final List<_Particle> _particles = [];
  final _rng = Random();

  GoalTile({required this.wx, required this.wy, this.isHole = false, this.gz = 0.0}) {
    _gx = wx / 2.0;
    _gy = wy / 2.0;
    // Seed initial particles
    for (var i = 0; i < 4; i++) {
      _spawnParticle();
    }
  }

  double get depth => isoDepth(_gx, _gy, gz + 0.05);

  bool marbleInRange(Vector2 marbleWorldPos) {
    final dx = marbleWorldPos.x - wx;
    final dy = marbleWorldPos.y - wy;
    return sqrt(dx * dx + dy * dy) < 1.2;
  }

  void update(double dt) {
    _time += dt;

    for (final p in _particles) {
      p.position.x += p.velocity.x * dt;
      p.position.y += p.velocity.y * dt;
      p.opacity -= dt * 0.6;
    }
    _particles.removeWhere((p) => p.opacity <= 0);
    while (_particles.length < 4) {
      _spawnParticle();
    }
  }

  void _spawnParticle() {
    _particles.add(_Particle(
      position: Vector2(
        (_rng.nextDouble() - 0.5) * tileW * 0.3,
        (_rng.nextDouble() - 0.5) * tileH * 0.3,
      ),
      velocity: Vector2(
        (_rng.nextDouble() - 0.5) * 12,
        isHole
            ? (_rng.nextDouble() * 18 + 8)   // drift downward into the pit
            : -(_rng.nextDouble() * 18 + 8),  // drift upward (standard goal)
      ),
      opacity: 1.0,
    ));
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    final base = isoToScreen(_gx, _gy, gz);
    final cx = base.x + cameraOffset.x;
    final cy = base.y + cameraOffset.y;

    // Pulse: sine wave, 1.5s period
    final pulse = (sin(_time * (2 * pi / 1.5)) + 1) / 2;

    if (isHole) {
      _renderHole(canvas, cx, cy, pulse);
    } else {
      _renderStandard(canvas, cx, cy, pulse);
    }
  }

  void _renderStandard(Canvas canvas, double cx, double cy, double pulse) {
    const baseColor   = Color(0xFF00695C);
    const accentColor = Color(0xFF00E5FF);
    final pulseColor  = Color.lerp(baseColor, accentColor, pulse)!;

    // 1. Base floor diamond
    _drawDiamond(canvas, cx, cy, tileW, tileH, baseColor);
    // 2. Inner pulsing diamond
    _drawDiamond(canvas, cx, cy, tileW * 0.6, tileH * 0.6, pulseColor);
    // 3. Rim
    _drawDiamondBorder(canvas, cx, cy, tileW, tileH,
        accentColor.withValues(alpha: 0.4));
    // 4. Upward chevron ∧
    _drawChevron(canvas, cx, cy, pointDown: false, color: accentColor);
    // 5. Particles drifting upward
    _drawParticles(canvas, cx, cy, accentColor);
  }

  void _renderHole(Canvas canvas, double cx, double cy, double pulse) {
    const accentColor = Color(0xFF00E5FF);

    // No fill — floor tile at this position was removed so the sky shows through.
    // Glowing cyan rim marks the target for the player.
    _drawDiamondBorder(canvas, cx, cy, tileW, tileH,
        accentColor.withValues(alpha: 0.55 + pulse * 0.35));
    // Slightly larger outer glow ring for readability.
    _drawDiamondBorder(canvas, cx, cy, tileW * 1.12, tileH * 1.12,
        accentColor.withValues(alpha: 0.18 + pulse * 0.12));
    // Downward chevron ∨ — points into the hole.
    _drawChevron(canvas, cx, cy, pointDown: true, color: accentColor);
    // Particles drifting downward.
    _drawParticles(canvas, cx, cy, accentColor);
  }

  void _drawChevron(Canvas canvas, double cx, double cy,
      {required bool pointDown, required Color color}) {
    final chevronPaint = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const s = 6.0;
    final Path chevronPath;
    if (pointDown) {
      // ∨  — tip points downward
      chevronPath = Path()
        ..moveTo(cx - s, cy - s * 0.5)
        ..lineTo(cx,     cy + s * 0.5)
        ..lineTo(cx + s, cy - s * 0.5);
    } else {
      // ∧  — tip points upward
      chevronPath = Path()
        ..moveTo(cx - s, cy + s * 0.5)
        ..lineTo(cx,     cy - s * 0.5)
        ..lineTo(cx + s, cy + s * 0.5);
    }
    canvas.drawPath(chevronPath, chevronPaint);
  }

  void _drawParticles(Canvas canvas, double cx, double cy, Color accentColor) {
    for (final p in _particles) {
      canvas.drawCircle(
        Offset(cx + p.position.x, cy + p.position.y),
        2.0,
        Paint()..color = accentColor.withValues(alpha: p.opacity.clamp(0, 1)),
      );
    }
  }

  static void _drawDiamond(
      Canvas canvas, double cx, double cy, double w, double h, Color color) {
    canvas.drawPath(_diamondPath(cx, cy, w, h), Paint()..color = color);
  }

  static void _drawDiamondBorder(
      Canvas canvas, double cx, double cy, double w, double h, Color color) {
    canvas.drawPath(
      _diamondPath(cx, cy, w, h),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  static Path _diamondPath(double cx, double cy, double w, double h) {
    return Path()
      ..moveTo(cx,         cy - h / 2)
      ..lineTo(cx + w / 2, cy)
      ..lineTo(cx,         cy + h / 2)
      ..lineTo(cx - w / 2, cy)
      ..close();
  }
}
