import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

/// Hole — visual + proximity detection. No physics body.
class Hole {
  final double wx;
  final double wy;
  final double radius;

  late final double _gx;
  late final double _gy;

  Hole({required this.wx, required this.wy, this.radius = 0.9}) {
    _gx = wx / 2.0;
    _gy = wy / 2.0;
  }

  double get depth => isoDepth(_gx, _gy, 0.05); // just above floor

  /// Returns true if [marbleWorldPos] is close enough to fall.
  bool marbleInRange(Vector2 marbleWorldPos) {
    final dx = marbleWorldPos.x - wx;
    final dy = marbleWorldPos.y - wy;
    return sqrt(dx * dx + dy * dy) < radius + 0.2;
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    final base = isoToScreen(_gx, _gy, 0);
    final cx = base.x + cameraOffset.x;
    final cy = base.y + cameraOffset.y;

    // Iso-ellipse dimensions that sit flush with the floor angle
    final ew = tileW * 0.4 * radius;
    final eh = tileH * 0.4 * radius;

    // Outer ellipse
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: ew, height: eh),
      Paint()..color = const Color(0xFF0A0A0F),
    );

    // Inner ellipse — darker center for depth illusion
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: ew * 0.7, height: eh * 0.7),
      Paint()..color = const Color(0xFF050507),
    );

    // Rim highlight — top-left arc
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy), width: ew, height: eh),
      pi,         // start at left
      pi / 2,     // quarter arc to top
      false,
      Paint()
        ..color = const Color(0xFF1C1E2C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }
}
