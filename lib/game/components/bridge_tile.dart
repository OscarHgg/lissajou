import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

/// A tile that forms a bridge across a gap when activated by wave interference.
///
/// When inactive the gap renders as a dark chasm and the marble falls through.
/// When active the bridge rises, glows, and the marble can cross safely for
/// [activeDuration] seconds before it collapses again.
class BridgeTile {
  final int gx;
  final int gy;

  bool isActive = false;
  double _timer = 0;
  double _riseProgress = 0; // 0 = fully down, 1 = fully up (animated)

  static const double activeDuration = 2.5; // seconds the bridge stays up
  static const double _riseSpeed     = 4.0; // normalised units/s

  BridgeTile(this.gx, this.gy);

  double get depth => isoDepth(gx.toDouble(), gy.toDouble(), 0.02);

  void activate() {
    isActive = true;
    _timer   = activeDuration;
  }

  void update(double dt) {
    if (isActive) {
      _timer -= dt;
      if (_timer <= 0) {
        isActive = false;
        _timer   = 0;
      }
    }

    // Animate rise/fall smoothly.
    final target = isActive ? 1.0 : 0.0;
    _riseProgress += (_riseProgress < target ? _riseSpeed : -_riseSpeed) * dt;
    _riseProgress  = _riseProgress.clamp(0.0, 1.0);
  }

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    final base = isoToScreen(gx.toDouble(), gy.toDouble(), 0);
    final cx = base.x + cameraOffset.x;
    final cy = base.y + cameraOffset.y;

    final t    = _riseProgress;
    final ease = t * t * (3 - 2 * t); // smooth-step

    if (ease < 0.01) {
      // Fully collapsed — draw dark chasm.
      _drawChasm(canvas, cx, cy, 1.0);
      return;
    }

    // Blend: chasm fades out, bridge fades in.
    _drawChasm(canvas, cx, cy, 1.0 - ease);
    _drawBridge(canvas, cx, cy, ease);
  }

  void _drawChasm(Canvas canvas, double cx, double cy, double alpha) {
    // Dark void — same visual language as the hole goal tile.
    final a = (alpha * 255).round();

    // Side faces — dark stone edges showing depth.
    final edgeH = tileH * 0.35 * alpha;

    // Right side face.
    canvas.drawPath(
      Path()
        ..moveTo(cx,           cy)
        ..lineTo(cx + tileW/2, cy - tileH/2)
        ..lineTo(cx + tileW/2, cy - tileH/2 + edgeH)
        ..lineTo(cx,           cy + edgeH)
        ..close(),
      Paint()..color = Color.fromARGB(a, 40, 35, 30),
    );
    // Left side face.
    canvas.drawPath(
      Path()
        ..moveTo(cx,           cy)
        ..lineTo(cx - tileW/2, cy - tileH/2)
        ..lineTo(cx - tileW/2, cy - tileH/2 + edgeH)
        ..lineTo(cx,           cy + edgeH)
        ..close(),
      Paint()..color = Color.fromARGB(a, 30, 25, 20),
    );

    // Top face — very dark void.
    canvas.drawPath(
      _diamondPath(cx, cy, tileW, tileH),
      Paint()..color = Color.fromARGB(a, 15, 12, 10),
    );

    // Subtle inner glow — hints at depth.
    canvas.drawPath(
      _diamondPath(cx, cy, tileW * 0.45, tileH * 0.45),
      Paint()..color = Color.fromARGB((a * 0.4).round(), 0, 180, 200),
    );
  }

  void _drawBridge(Canvas canvas, double cx, double cy, double alpha) {
    const baseColor   = Color(0xFF004D40);
    const activeColor = Color(0xFF00E5FF);

    final a = (alpha * 255).round();

    // Side faces — teal stone.
    final edgeH = 4.0 * alpha;
    canvas.drawPath(
      Path()
        ..moveTo(cx,           cy)
        ..lineTo(cx + tileW/2, cy - tileH/2)
        ..lineTo(cx + tileW/2, cy - tileH/2 + edgeH)
        ..lineTo(cx,           cy + edgeH)
        ..close(),
      Paint()..color = Color.fromARGB(a, 0, 77, 64),
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx,           cy)
        ..lineTo(cx - tileW/2, cy - tileH/2)
        ..lineTo(cx - tileW/2, cy - tileH/2 + edgeH)
        ..lineTo(cx,           cy + edgeH)
        ..close(),
      Paint()..color = Color.fromARGB(a, 0, 55, 48),
    );

    // Top face.
    canvas.drawPath(
      _diamondPath(cx, cy, tileW, tileH),
      Paint()..color = Color.fromARGB(a, baseColor.r.toInt(), baseColor.g.toInt(), baseColor.b.toInt()),
    );

    // Pulse: brightness based on remaining time fraction.
    final timeFrac = (_timer / activeDuration).clamp(0.0, 1.0);
    final pulse    = sin(timeFrac * pi * 6) * 0.5 + 0.5; // ripples as timer expires
    canvas.drawPath(
      _diamondPath(cx, cy, tileW * 0.65, tileH * 0.65),
      Paint()..color = Color.fromARGB(
        (a * (0.3 + pulse * 0.5)).round(),
        activeColor.r.toInt(), activeColor.g.toInt(), activeColor.b.toInt(),
      ),
    );

    // Border.
    canvas.drawPath(
      _diamondPath(cx, cy, tileW, tileH),
      Paint()
        ..color = Color.fromARGB((a * 0.4).round(),
            activeColor.r.toInt(), activeColor.g.toInt(), activeColor.b.toInt())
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
