import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

/// An amber-glowing descent hole on the main roguelike floor.
/// The marble enters an encounter arena when it rolls over this tile.
class DescentHoleTile {
  final double gx;
  final double gy;

  double _time = 0;

  /// World-unit radius within which the marble triggers descent.
  static const double activationRange = 1.8;

  DescentHoleTile(this.gx, this.gy);

  double get depth => isoDepth(gx, gy, 0.05);

  bool inRange(Vector2 worldPos) {
    final dx = worldPos.x - gx * 2;
    final dy = worldPos.y - gy * 2;
    return dx * dx + dy * dy < activationRange * activationRange;
  }

  void update(double dt) {
    _time += dt;
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    final base = isoToScreen(gx, gy, 0);
    final cx = base.x + cameraOffset.x;
    final cy = base.y + cameraOffset.y;

    final pulse = (sin(_time * (2 * pi / 1.2)) + 1) / 2;

    // Hollow void — fill the full tile top face with near-black so the
    // floor tile beneath is completely hidden, making the hole look empty.
    _drawDiamond(canvas, cx, cy, tileW, tileH, const Color(0xFF050200));

    // Subtle depth gradient — faint amber glow from the depths.
    _drawDiamond(
        canvas, cx, cy + tileH * 0.12, tileW * 0.55, tileH * 0.38,
        Color.fromRGBO(180, 60, 0, 0.10 + pulse * 0.10));

    // Amber rim — glowing edge of the hole.
    _drawDiamondBorder(
        canvas, cx, cy, tileW, tileH,
        Color.fromRGBO(255, 140, 0, 0.45 + pulse * 0.35));

    // Downward chevron ∨
    canvas.drawPath(
      Path()
        ..moveTo(cx - 6, cy - 2)
        ..lineTo(cx, cy + 4)
        ..lineTo(cx + 6, cy - 2),
      Paint()
        ..color = Color.fromRGBO(255, 140, 0, 0.65 + pulse * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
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
        ..strokeWidth = 1.5,
    );
  }

  static Path _diamondPath(double cx, double cy, double w, double h) {
    return Path()
      ..moveTo(cx, cy - h / 2)
      ..lineTo(cx + w / 2, cy)
      ..lineTo(cx, cy + h / 2)
      ..lineTo(cx - w / 2, cy)
      ..close();
  }
}
