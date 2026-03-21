import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

/// Floor tile — no physics, visual only. Rendered via IsoWorld.
///
/// Flat tiles (isRamp=false) use the original uniform rendering.
/// Ramp tiles (isRamp=true) use per-corner gz so the top face tilts into a
/// smooth diagonal instead of snapping to a flat step.
class FloorTile {
  final double gx;
  final double gy;
  final double gz;
  final bool isRamp;
  /// True for tiles in a gyroscope level where the marble moves freely with
  /// tilt — rendered in a warm stone palette to contrast the magnetic (normal)
  /// checkpoint tiles, which use the standard cool blue-grey look.
  final bool isGyroFree;

  FloorTile(this.gx, this.gy,
      [this.gz = 0.0, this.isRamp = false, this.isGyroFree = false]);

  double get depth => isoDepth(gx, gy, gz);

  void renderIso(
    Canvas canvas,
    Vector2 cameraOffset, [
    double Function(double, double)? heightAt,
    double Function(double, double)? staticGzAt,
  ]) {
    if (isGyroFree) {
      _renderGyroFree(canvas, cameraOffset);
    } else if (isRamp && staticGzAt != null) {
      _renderRamp(canvas, cameraOffset, heightAt, staticGzAt);
    } else if (heightAt == null) {
      // Fast path: no wave field active — skip 3×3 sub-tile grid (36 draw
      // calls) and render as a single diamond (3 draw calls). Roguelike
      // floors have hundreds of tiles so this is a significant win.
      _renderSimple(canvas, cameraOffset);
    } else {
      _renderFlat(canvas, cameraOffset, heightAt);
    }
  }

  // ── Gyro-free surface rendering (single flat diamond — no sub-tile grid) ──
  // All adjacent gyro-free tiles render at the same colour with no seam lines,
  // so they read as one continuous warm-stone surface.

  void _renderGyroFree(Canvas canvas, Vector2 cameraOffset) {
    final base = isoToScreen(gx, gy, gz);
    final cx   = base.x + cameraOffset.x;
    final cy   = base.y + cameraOffset.y;
    const edgeH = 4.0;

    // Right side face
    canvas.drawPath(
      Path()
        ..moveTo(cx + tileW / 2, cy)
        ..lineTo(cx,             cy + tileH / 2)
        ..lineTo(cx,             cy + tileH / 2 + edgeH)
        ..lineTo(cx + tileW / 2, cy + edgeH)
        ..close(),
      Paint()..color = const Color(0xFF6A6050),
    );

    // Left side face
    canvas.drawPath(
      Path()
        ..moveTo(cx - tileW / 2, cy)
        ..lineTo(cx,             cy + tileH / 2)
        ..lineTo(cx,             cy + tileH / 2 + edgeH)
        ..lineTo(cx - tileW / 2, cy + edgeH)
        ..close(),
      Paint()..color = const Color(0xFF5A5040),
    );

    // Top diamond face — single flat colour, no stroke, merges with neighbours
    canvas.drawPath(
      Path()
        ..moveTo(cx,             cy - tileH / 2)
        ..lineTo(cx + tileW / 2, cy)
        ..lineTo(cx,             cy + tileH / 2)
        ..lineTo(cx - tileW / 2, cy)
        ..close(),
      Paint()..color = const Color(0xFF9A9070),
    );
  }

  // ── Simple rendering (fast path — single diamond, no wave field) ─────────

  void _renderSimple(Canvas canvas, Vector2 cameraOffset) {
    final base = isoToScreen(gx, gy, gz);
    final cx   = base.x + cameraOffset.x;
    final cy   = base.y + cameraOffset.y;
    const edgeH = 4.0;

    canvas.drawPath(
      Path()
        ..moveTo(cx + tileW / 2, cy)
        ..lineTo(cx,             cy + tileH / 2)
        ..lineTo(cx,             cy + tileH / 2 + edgeH)
        ..lineTo(cx + tileW / 2, cy + edgeH)
        ..close(),
      Paint()..color = const Color(0xFF536070),
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - tileW / 2, cy)
        ..lineTo(cx,             cy + tileH / 2)
        ..lineTo(cx,             cy + tileH / 2 + edgeH)
        ..lineTo(cx - tileW / 2, cy + edgeH)
        ..close(),
      Paint()..color = const Color(0xFF435060),
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx,             cy - tileH / 2)
        ..lineTo(cx + tileW / 2, cy)
        ..lineTo(cx,             cy + tileH / 2)
        ..lineTo(cx - tileW / 2, cy)
        ..close(),
      Paint()..color = const Color(0xFF7A8CA0),
    );
  }

  // ── Flat rendering (original look — all sub-tiles at uniform gz) ─────────

  void _renderFlat(Canvas canvas, Vector2 cameraOffset,
      double Function(double, double)? heightAt) {
    const n     = 3;
    const subW  = tileW / n;
    const subH  = tileH / n;
    const edgeH = 4.0;

    for (int di = 0; di < n; di++) {
      for (int dj = 0; dj < n; dj++) {
        final sgx  = gx + (di - 1.0) / n;
        final sgy  = gy + (dj - 1.0) / n;
        final d    = heightAt?.call(sgx, sgy) ?? 0.0;
        final base = isoToScreen(sgx, sgy, gz);
        final cx   = base.x + cameraOffset.x;
        final cy   = base.y + cameraOffset.y - d;

        final t = (d / 9.0).clamp(-1.0, 1.0);

        // Gyro-free tiles (tilt-controlled movement) use a warm sand palette so
        // they read as "active zones". Magnetic checkpoint tiles — and normal
        // tiles — use the standard cool blue-grey.
        final Color face, rightSide, leftSide;
        if (isGyroFree) {
          face      = t >= 0
              ? Color.lerp(const Color(0xFF9A9070), const Color(0xFFBAB08A), t)!
              : Color.lerp(const Color(0xFF9A9070), const Color(0xFF706850), -t)!;
          rightSide = t >= 0
              ? Color.lerp(const Color(0xFF6A6050), const Color(0xFF857560), t)!
              : Color.lerp(const Color(0xFF6A6050), const Color(0xFF4A4234), -t)!;
          leftSide  = t >= 0
              ? Color.lerp(const Color(0xFF5A5040), const Color(0xFF706050), t)!
              : Color.lerp(const Color(0xFF5A5040), const Color(0xFF3A3228), -t)!;
        } else {
          face      = t >= 0
              ? Color.lerp(const Color(0xFF7A8CA0), const Color(0xFF9BBDD4), t)!
              : Color.lerp(const Color(0xFF7A8CA0), const Color(0xFF566070), -t)!;
          rightSide = t >= 0
              ? Color.lerp(const Color(0xFF536070), const Color(0xFF728EA4), t)!
              : Color.lerp(const Color(0xFF536070), const Color(0xFF334050), -t)!;
          leftSide  = t >= 0
              ? Color.lerp(const Color(0xFF435060), const Color(0xFF627E94), t)!
              : Color.lerp(const Color(0xFF435060), const Color(0xFF233040), -t)!;
        }

        canvas.drawPath(
          Path()
            ..moveTo(cx + subW / 2, cy)
            ..lineTo(cx,            cy + subH / 2)
            ..lineTo(cx,            cy + subH / 2 + edgeH)
            ..lineTo(cx + subW / 2, cy + edgeH)
            ..close(),
          Paint()..color = rightSide,
        );
        canvas.drawPath(
          Path()
            ..moveTo(cx - subW / 2, cy)
            ..lineTo(cx,            cy + subH / 2)
            ..lineTo(cx,            cy + subH / 2 + edgeH)
            ..lineTo(cx - subW / 2, cy + edgeH)
            ..close(),
          Paint()..color = leftSide,
        );
        canvas.drawPath(_diamond(cx, cy, subW, subH), Paint()..color = face);
        canvas.drawPath(
          _diamond(cx, cy, subW, subH),
          Paint()
            ..color = const Color(0x445A6E80)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5,
        );

        // Gyro-free tiles get a subtle diagonal hatching to reinforce "move here".
        if (isGyroFree) {
          final hatch = Paint()
            ..color = const Color(0x28FFFFFF)
            ..strokeWidth = 0.5;
          canvas.drawLine(
              Offset(cx - subW * 0.25, cy - subH * 0.35),
              Offset(cx + subW * 0.25, cy + subH * 0.35), hatch);
          canvas.drawLine(
              Offset(cx - subW * 0.10, cy - subH * 0.35),
              Offset(cx + subW * 0.40, cy + subH * 0.35), hatch);
        }
      }
    }
  }

  // ── Ramp rendering (per-corner gz → tilted top face = smooth diagonal) ───

  void _renderRamp(
    Canvas canvas,
    Vector2 cameraOffset,
    double Function(double, double)? heightAt,
    double Function(double, double) staticGzAt,
  ) {
    const n    = 3;
    const step = 1.0 / (2 * n); // half sub-tile = 1/6 for n=3

    for (int di = 0; di < n; di++) {
      for (int dj = 0; dj < n; dj++) {
        final sgx = gx + (di - 1.0) / n;
        final sgy = gy + (dj - 1.0) / n;
        final d   = heightAt?.call(sgx, sgy) ?? 0.0;

        // Each corner samples its own gz so the face tilts along the slope.
        Vector2 cs(double cgx, double cgy) {
          final s = isoToScreen(cgx, cgy, staticGzAt(cgx, cgy));
          return Vector2(s.x + cameraOffset.x, s.y + cameraOffset.y - d);
        }

        final cTop    = cs(sgx - step, sgy - step);
        final cRight  = cs(sgx + step, sgy - step);
        final cBottom = cs(sgx + step, sgy + step);
        final cLeft   = cs(sgx - step, sgy + step);

        const edgeH = 4.0;

        final t = (d / 9.0).clamp(-1.0, 1.0);
        final face = t >= 0
            ? Color.lerp(const Color(0xFF7A8CA0), const Color(0xFF9BBDD4), t)!
            : Color.lerp(const Color(0xFF7A8CA0), const Color(0xFF566070), -t)!;
        final rightSide = t >= 0
            ? Color.lerp(const Color(0xFF536070), const Color(0xFF728EA4), t)!
            : Color.lerp(const Color(0xFF536070), const Color(0xFF334050), -t)!;
        final leftSide = t >= 0
            ? Color.lerp(const Color(0xFF435060), const Color(0xFF627E94), t)!
            : Color.lerp(const Color(0xFF435060), const Color(0xFF233040), -t)!;

        // Right side face: cRight → cBottom, drops by edgeH.
        canvas.drawPath(
          Path()
            ..moveTo(cRight.x,  cRight.y)
            ..lineTo(cBottom.x, cBottom.y)
            ..lineTo(cBottom.x, cBottom.y + edgeH)
            ..lineTo(cRight.x,  cRight.y  + edgeH)
            ..close(),
          Paint()..color = rightSide,
        );

        // Left side face: cLeft → cBottom, drops by edgeH.
        canvas.drawPath(
          Path()
            ..moveTo(cLeft.x,   cLeft.y)
            ..lineTo(cBottom.x, cBottom.y)
            ..lineTo(cBottom.x, cBottom.y + edgeH)
            ..lineTo(cLeft.x,   cLeft.y   + edgeH)
            ..close(),
          Paint()..color = leftSide,
        );

        // Top face — tilted quad.
        final topPath = Path()
          ..moveTo(cTop.x,    cTop.y)
          ..lineTo(cRight.x,  cRight.y)
          ..lineTo(cBottom.x, cBottom.y)
          ..lineTo(cLeft.x,   cLeft.y)
          ..close();
        canvas.drawPath(topPath, Paint()..color = face);
        canvas.drawPath(
          topPath,
          Paint()
            ..color = const Color(0x445A6E80)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5,
        );
      }
    }
  }

  static Path _diamond(double cx, double cy, double w, double h) {
    return Path()
      ..moveTo(cx,         cy - h / 2)
      ..lineTo(cx + w / 2, cy)
      ..lineTo(cx,         cy + h / 2)
      ..lineTo(cx - w / 2, cy)
      ..close();
  }
}
