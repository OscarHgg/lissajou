import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../iso_utils.dart';

/// Physics-only wall. Body is created directly in the Forge2D world.
/// Rendering is handled by [WallBlockVisual] in the IsoWorld layer.
class WallBlock {
  final double wx; // world x center
  final double wy; // world y center
  final double ww; // world width
  final double wh; // world height

  late final Body body;

  WallBlock({
    required this.wx,
    required this.wy,
    required this.ww,
    required this.wh,
  });

  void createBody(Forge2DWorld world) {
    final bodyDef = BodyDef()
      ..type = BodyType.static
      ..position = Vector2(wx, wy);

    final shape = PolygonShape()..setAsBoxXY(ww / 2, wh / 2);

    final fixtureDef = FixtureDef(shape)
      ..friction = 0.3
      ..restitution = 0.0;

    body = world.createBody(bodyDef)..createFixture(fixtureDef);
  }

  void destroyBody(Forge2DWorld world) {
    world.destroyBody(body);
  }
}

/// Visual-only representation of a wall block. Added to [IsoWorld].
class WallBlockVisual {
  final double wx;
  final double wy;
  final double ww;
  final double wh;

  late final double _gx;
  late final double _gy;

  WallBlockVisual({
    required this.wx,
    required this.wy,
    required this.ww,
    required this.wh,
  }) {
    _gx = wx / 2.0;
    _gy = wy / 2.0;
  }

  // Use front-corner depth so the wall sorts correctly against objects in front of it.
  // Grid half-extents: ww/4 and wh/4 (world ÷ 2 for grid, then ÷ 2 for half).
  double get depth => _gx + ww / 4 + _gy + wh / 4;

  void renderIso(Canvas canvas, Vector2 cameraOffset) {
    // (cx, cy) = screen center of the wall's TOP face (gz=1 lifts it wallH px up).
    final base = isoToScreen(_gx, _gy, 1);
    final cx = base.x + cameraOffset.x;
    final cy = base.y + cameraOffset.y;

    // Screen half-extents for each iso axis:
    //   +gx direction → screen (tileW/4, tileH/4) per world unit of half-width
    //   +gy direction → screen (-tileW/4, tileH/4) per world unit of half-height
    final rX = (ww / 2) * (tileW / 4);  // +gx screen-x offset
    final rY = (ww / 2) * (tileH / 4);  // +gx screen-y offset
    final dX = -(wh / 2) * (tileW / 4); // +gy screen-x offset (negative)
    final dY = (wh / 2) * (tileH / 4);  // +gy screen-y offset

    // Top face — diamond centered on (cx, cy).
    // Corners: back (far/top), right (screen-right), front (near/bottom), left (screen-left).
    final topFace = Path()
      ..moveTo(cx - rX - dX, cy - rY - dY)  // back
      ..lineTo(cx + rX - dX, cy + rY - dY)  // right
      ..lineTo(cx + rX + dX, cy + rY + dY)  // front
      ..lineTo(cx - rX + dX, cy - rY + dY)  // left
      ..close();

    // Right side face (gx+ face, visible from screen-right): right→front edge drops wallH.
    final rightFace = Path()
      ..moveTo(cx + rX - dX, cy + rY - dY)          // right top
      ..lineTo(cx + rX + dX, cy + rY + dY)          // front top
      ..lineTo(cx + rX + dX, cy + rY + dY + wallH)  // front bottom
      ..lineTo(cx + rX - dX, cy + rY - dY + wallH)  // right bottom
      ..close();

    // Left side face (gy+ face, visible from screen-left): left→front edge drops wallH.
    final leftFace = Path()
      ..moveTo(cx - rX + dX, cy - rY + dY)          // left top
      ..lineTo(cx + rX + dX, cy + rY + dY)          // front top
      ..lineTo(cx + rX + dX, cy + rY + dY + wallH)  // front bottom
      ..lineTo(cx - rX + dX, cy - rY + dY + wallH)  // left bottom
      ..close();

    // Draw back-to-front: side faces first, top face last.
    canvas.drawPath(rightFace, Paint()..color = const Color(0xFF141826));
    canvas.drawPath(leftFace, Paint()..color = const Color(0xFF1E2235));
    canvas.drawPath(topFace, Paint()..color = const Color(0xFF2A2F45));

    // Rim highlight on top edge
    canvas.drawPath(
      topFace,
      Paint()
        ..color = const Color(0xFF3D4460)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }
}
