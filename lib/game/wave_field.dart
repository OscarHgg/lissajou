import 'dart:typed_data';
import 'package:flame_forge2d/flame_forge2d.dart';

/// Per-tile coupled-oscillator wave simulation.
///
/// Uses typed arrays (Float64List / Int32List) and pre-computed neighbor
/// indices so the hot update loop has zero allocations and no string ops.
///
/// Sources:
///   - [press]   — continuous downward push (marble weight, called each frame)
///   - [excite]  — instantaneous velocity impulse (player tap / pulse)
class WaveField {
  final List<(int, int, String)> _tiles;
  final Map<String, int>      _keyToIndex;

  final Float64List _h;     // height displacement, px (+ = raised)
  final Float64List _v;     // velocity, px/s
  final Float64List _hSnap; // snapshot buffer — reused every frame, no alloc
  final Int32List   _nbr;   // 4 neighbor indices per tile (flat); -1 = boundary

  final double _k;    // spring stiffness (default 80.0)
  final double _damp; // damping — lower = waves travel further (default 1.8)
  static const double _maxH = 16.0;

  factory WaveField(Set<String> tiles, {double k = 80.0, double damp = 1.8}) {
    final tileList = tiles.map((key) {
      final i = key.indexOf(',');
      return (int.parse(key.substring(0, i)), int.parse(key.substring(i + 1)), key);
    }).toList();

    final keyToIndex = <String, int>{};
    for (int i = 0; i < tileList.length; i++) {
      keyToIndex[tileList[i].$3] = i;
    }

    final n   = tileList.length;
    final nbr = Int32List(n * 4);
    for (int i = 0; i < n; i++) {
      final (gx, gy, _) = tileList[i];
      nbr[i * 4 + 0] = keyToIndex['${gx + 1},$gy'] ?? -1;
      nbr[i * 4 + 1] = keyToIndex['${gx - 1},$gy'] ?? -1;
      nbr[i * 4 + 2] = keyToIndex['$gx,${gy + 1}'] ?? -1;
      nbr[i * 4 + 3] = keyToIndex['$gx,${gy - 1}'] ?? -1;
    }

    return WaveField._(tileList, keyToIndex,
        Float64List(n), Float64List(n), Float64List(n), nbr, k, damp);
  }

  WaveField._(this._tiles, this._keyToIndex,
      this._h, this._v, this._hSnap, this._nbr, this._k, this._damp);

  // ── Sources ────────────────────────────────────────────────────────────────

  /// Continuous downward pressure — call each frame with dt.
  void press(int gx, int gy, double dt) {
    final idx = _keyToIndex['$gx,$gy'];
    if (idx != null) _v[idx] -= 8.0 * dt;
  }

  /// Instantaneous velocity impulse at a single grid position.
  void excite(int gx, int gy, double amount) {
    final idx = _keyToIndex['$gx,$gy'];
    if (idx != null) _v[idx] += amount;
  }

  // ── Simulation ─────────────────────────────────────────────────────────────

  void update(double dt) {
    _hSnap.setAll(0, _h);

    final n = _tiles.length;
    for (int i = 0; i < n; i++) {
      final h = _hSnap[i];
      final v = _v[i];

      double nSum = 0;
      final base = i * 4;
      for (int d = 0; d < 4; d++) {
        final ni = _nbr[base + d];
        if (ni >= 0) nSum += _hSnap[ni];
      }

      final avg = nSum / 4.0;
      final a   = _k * (avg - h) - _damp * v;
      final nv  = v + a * dt;
      _v[i] = nv;
      _h[i] = (h + nv * dt).clamp(-_maxH, _maxH);
    }
  }

  // ── Queries ────────────────────────────────────────────────────────────────

  /// Height displacement in screen pixels (+ = raised, - = depressed).
  double heightAt(int gx, int gy) {
    final idx = _keyToIndex['$gx,$gy'];
    return idx != null ? _h[idx] : 0.0;
  }

  /// Velocity in screen pixels/s (+ = moving upward).
  double velocityAt(int gx, int gy) {
    final idx = _keyToIndex['$gx,$gy'];
    return idx != null ? _v[idx] : 0.0;
  }

  /// World-space force Vector2 from the local slope at [worldX], [worldY].
  /// Marble is pushed away from raised tiles (rolls downhill).
  Vector2 slopeForce(double worldX, double worldY) {
    final gx = (worldX / 2).round();
    final gy = (worldY / 2).round();
    final dfdx = heightAt(gx + 1, gy) - heightAt(gx - 1, gy);
    final dfdy = heightAt(gx, gy + 1) - heightAt(gx, gy - 1);
    return Vector2(-dfdx * 3, -dfdy * 3);
  }
}
