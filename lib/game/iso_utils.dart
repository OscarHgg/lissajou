import 'package:flame_forge2d/flame_forge2d.dart';

// Tile dimensions in screen pixels
const double tileW = 128.0;
const double tileH = 64.0;
const double wallH = 48.0;

/// Convert isometric grid coords to screen position (top-center of tile).
Vector2 isoToScreen(double gx, double gy, double gz) {
  return Vector2(
    (gx - gy) * (tileW / 2),
    (gx + gy) * (tileH / 2) - gz * wallH,
  );
}

/// Depth sort key — lower value renders first (drawn behind higher values).
double isoDepth(double gx, double gy, double gz) => gx + gy + gz * 0.01;

/// Convert Forge2D world position to isometric grid coords.
/// World space is flat (gz=0 for floor, gz=1 for wall tops).
Vector2 worldToGrid(Vector2 worldPos) =>
    Vector2(worldPos.x / 2.0, worldPos.y / 2.0);

/// Inverse of isoToScreen — screen position (relative to world origin, no
/// camera offset applied) back to isometric grid coords.
Vector2 screenToGrid(double sx, double sy) {
  return Vector2(
    sx / tileW + sy / tileH,
    sy / tileH - sx / tileW,
  );
}
