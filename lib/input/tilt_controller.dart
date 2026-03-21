import 'dart:async';
import 'dart:math';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:sensors_plus/sensors_plus.dart';

class TiltController {
  static const double gravityScale = 4.5;   // tune here: lower = slower marble
  static const double maxMagnitude = 15.0;
  // Tuning: increase lerpSpeed for snappier feel, decrease for smoother
  static const double lerpSpeed = 8.0;

  // 1/√2 — rotates device axes 45° to align with iso screen axes.
  // Device tilt RIGHT  → ball moves screen-RIGHT (not diagonal).
  // Device tilt FORWARD (top away) → ball moves screen-UP.
  static const double _kSqrtHalf = 0.7071067811865476;

  final Vector2 _current = Vector2.zero();
  final Vector2 _target = Vector2.zero();
  final Vector2 _bias = Vector2.zero();

  StreamSubscription<AccelerometerEvent>? _sub;
  bool _calibrated = false;
  final List<Vector2> _calibSamples = [];

  void init() {
    _sub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(_onAccel);
  }

  /// Re-run calibration from the device's current resting position.
  /// Call at every level start so drift from holding angle is zeroed out.
  void recalibrate() {
    _calibrated = false;
    _calibSamples.clear();
    _bias.setZero();
    _current.setZero();
    _target.setZero();
  }

  void _onAccel(AccelerometerEvent e) {
    if (!_calibrated) {
      _calibSamples.add(Vector2(e.x, e.y));
      if (_calibSamples.length >= 5) {
        _bias.setZero();
        for (final s in _calibSamples) {
          _bias.add(s);
        }
        _bias.scale(1.0 / _calibSamples.length);
        _calibrated = true;
      }
      return;
    }

    // Calibrated device tilt in portrait orientation:
    //   ax > 0 when device tilts right (right side goes down)
    //   ay < 0 when device tilts forward (top goes away from user)
    final ax = -(e.x - _bias.x); // negated: corrects mirrored tilt on this device
    final ay = e.y - _bias.y;

    // Rotate 45° to align with isometric screen axes.
    // The iso projection maps world-X to screen diagonal (right+down) and
    // world-Y to screen diagonal (left+down). To get cardinal screen movement
    // from cardinal device tilts, rotate the input 45°:
    //
    //   world.x = (ax + ay) * kSqrtHalf  →  tilt right (ax>0) moves ball screen-RIGHT
    //   world.y = (-ax + ay) * kSqrtHalf →  tilt forward (ay<0) moves ball screen-UP
    //
    // Flip ax or ay signs below if the feel is inverted on your device.
    _target.x = (ax + ay) * _kSqrtHalf * gravityScale;
    _target.y = (-ax + ay) * _kSqrtHalf * gravityScale;

    final mag = _target.length;
    if (mag > maxMagnitude) {
      _target.scale(maxMagnitude / mag);
    }
  }

  void update(double dt) {
    final t = min(lerpSpeed * dt, 1.0);
    _current.x += (_target.x - _current.x) * t;
    _current.y += (_target.y - _current.y) * t;
  }

  Vector2 get gravity => _current;

  void dispose() {
    _sub?.cancel();
    _sub = null;
  }
}
