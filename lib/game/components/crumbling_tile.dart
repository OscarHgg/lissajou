import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

/// Visual states for a crumbling tile.
enum CrumbleState { idle, triggered, fallen }

/// A floor tile that crumbles and falls away after the marble rolls over it.
///
/// - **idle**: Renders with an amber tint to warn the player.
/// - **triggered**: Timer counting down — red cracks and position jitter.
/// - **fallen**: Removed from render and physics.
class CrumblingTile {
  final double gx;
  final double gy;
  final double gz;

  CrumbleState state = CrumbleState.idle;

  /// Time remaining before the tile falls (seconds).
  double _timer = 0;

  /// Total crumble duration.
  static const double crumbleTime = 1.5;

  final _rng = Random();

  CrumblingTile(this.gx, this.gy, this.gz);

  String get key => '${gx.round()},${gy.round()}';

  double get depth => isoDepth(gx, gy, gz);

  /// Call when the marble first touches this tile.
  void trigger() {
    if (state != CrumbleState.idle) return;
    state = CrumbleState.triggered;
    _timer = crumbleTime;
  }

  /// Returns true when the tile has just fallen (caller should remove it).
  bool update(double dt) {
    if (state != CrumbleState.triggered) return false;
    _timer -= dt;
    if (_timer <= 0) {
      state = CrumbleState.fallen;
      return true;
    }
    return false;
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    if (state == CrumbleState.fallen) return;

    final base = isoToScreen(gx, gy, gz);
    var cx = base.x + cameraOffset.x;
    var cy = base.y + cameraOffset.y;

    // Jitter when triggered.
    if (state == CrumbleState.triggered) {
      final intensity = (1.0 - _timer / crumbleTime) * 3.0;
      cx += (_rng.nextDouble() - 0.5) * intensity;
      cy += (_rng.nextDouble() - 0.5) * intensity;
    }

    const edgeH = 4.0;

    // Colour depends on state.
    final Color faceColor;
    final Color rightColor;
    final Color leftColor;
    if (state == CrumbleState.idle) {
      // Amber tint.
      faceColor = const Color(0xFF9A8A50);
      rightColor = const Color(0xFF706030);
      leftColor = const Color(0xFF605020);
    } else {
      // Red-tinted — progressively redder as timer runs out.
      final t = (1.0 - _timer / crumbleTime).clamp(0.0, 1.0);
      faceColor = Color.lerp(const Color(0xFF9A8A50), const Color(0xFFAA3030), t)!;
      rightColor = Color.lerp(const Color(0xFF706030), const Color(0xFF882020), t)!;
      leftColor = Color.lerp(const Color(0xFF605020), const Color(0xFF771818), t)!;
    }

    // Right side face.
    canvas.drawPath(
      Path()
        ..moveTo(cx + tileW / 2, cy)
        ..lineTo(cx, cy + tileH / 2)
        ..lineTo(cx, cy + tileH / 2 + edgeH)
        ..lineTo(cx + tileW / 2, cy + edgeH)
        ..close(),
      Paint()..color = rightColor,
    );

    // Left side face.
    canvas.drawPath(
      Path()
        ..moveTo(cx - tileW / 2, cy)
        ..lineTo(cx, cy + tileH / 2)
        ..lineTo(cx, cy + tileH / 2 + edgeH)
        ..lineTo(cx - tileW / 2, cy + edgeH)
        ..close(),
      Paint()..color = leftColor,
    );

    // Top diamond face.
    canvas.drawPath(
      Path()
        ..moveTo(cx, cy - tileH / 2)
        ..lineTo(cx + tileW / 2, cy)
        ..lineTo(cx, cy + tileH / 2)
        ..lineTo(cx - tileW / 2, cy)
        ..close(),
      Paint()..color = faceColor,
    );

    // Cracks when triggered.
    if (state == CrumbleState.triggered) {
      final crackPaint = Paint()
        ..color = const Color(0xBBCC2020)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      // Diagonal crack.
      canvas.drawLine(
        Offset(cx - tileW * 0.25, cy - tileH * 0.15),
        Offset(cx + tileW * 0.20, cy + tileH * 0.20),
        crackPaint,
      );
      // Cross crack.
      canvas.drawLine(
        Offset(cx + tileW * 0.10, cy - tileH * 0.25),
        Offset(cx - tileW * 0.15, cy + tileH * 0.15),
        crackPaint,
      );
    }
  }
}
