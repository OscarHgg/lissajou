import 'package:flame_forge2d/flame_forge2d.dart' show Vector2;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../game/lissajous_game.dart';

class HudOverlay extends StatefulWidget {
  final LissajousGame game;
  const HudOverlay({super.key, required this.game});

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> {
  late final Stream<void> _ticker;

  @override
  void initState() {
    super.initState();
    // Rebuild every frame by listening to game ticks via a periodic stream
    _ticker = Stream.periodic(const Duration(milliseconds: 50));
  }

  String _formatTime(double seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).floor().toString().padLeft(2, '0');
    final d = ((seconds * 10) % 10).floor().toString();
    return '$m:$s.$d';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<void>(
      stream: _ticker,
      builder: (context, _) {
        final phase = widget.game.phase;
        final isPlaying = phase == GamePhase.playing || phase == GamePhase.falling;
        if (phase == GamePhase.lost) return const SizedBox.shrink();

        return SafeArea(
          child: Stack(
            children: [
              // Top-left: home/menu button — always visible outside menu
              if (phase != GamePhase.menu)
                Positioned(
                  top: 12,
                  left: 12,
                  child: GestureDetector(
                    onTap: widget.game.returnToMenu,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x14000000),
                        border: Border.all(
                            color: const Color(0x22000000), width: 1),
                      ),
                      child: const Icon(
                        Icons.home_outlined,
                        color: Color(0x88000000),
                        size: 18,
                      ),
                    ),
                  ),
                ),

              // Top-left (below home button): hint text after 3 failures
              if (phase != GamePhase.menu && widget.game.hintText.isNotEmpty)
                Positioned(
                  top: 56,
                  left: 16,
                  right: 80,
                  child: Text(
                    widget.game.hintText,
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      color: const Color(0x882D3848),
                      letterSpacing: 1.2,
                    ),
                  ),
                ),

              // Top-right: timer
              Positioned(
                top: 16,
                right: 16,
                child: Text(
                  isPlaying ? _formatTime(widget.game.elapsedTime) : '',
                  style: GoogleFonts.spaceMono(
                    fontSize: 13,
                    color: const Color(0xCC2D3848),
                    letterSpacing: 1.0,
                  ),
                ),
              ),

              // Bottom-center-left: LOCKED badge when marble is held by a magnetic tile
              if (widget.game.showTiltIndicator &&
                  isPlaying &&
                  widget.game.isMarbleLocked)
                Positioned(
                  bottom: 90,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C3F80),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: const Color(0xFF5090FF), width: 1),
                        ),
                        child: Text(
                          'LOCKED  —  TILT TO RELEASE',
                          style: GoogleFonts.spaceMono(
                            fontSize: 10,
                            color: const Color(0xFF88BBFF),
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Bottom-right: tilt indicator (only for gyroscope levels)
              if (widget.game.showTiltIndicator && isPlaying)
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: _TiltIndicator(gravity: widget.game.tiltGravity),
                ),

              // Bottom-left: interference charge pips (only for interference levels)
              if (widget.game.showInterference && isPlaying)
                Positioned(
                  bottom: 24,
                  left: 20,
                  child: _InterferenceIndicator(
                    charges:    widget.game.interferenceCharges,
                    maxCharges: widget.game.interferenceMaxCharges,
                    nextTap:    widget.game.interferenceNextTap,
                  ),
                ),

              // Bottom-center: restart button
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: widget.game.restartLevel,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x11FFFFFF),
                        border: Border.all(
                          color: const Color(0x22FFFFFF),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.refresh,
                        color: Color(0x55000000),
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),

              // Countdown overlay
              if (phase == GamePhase.countdown)
                Center(
                  child: Text(
                    widget.game.countdownText,
                    style: GoogleFonts.spaceMono(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xCC2D3848),
                      letterSpacing: 4,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ── Interference charge indicator ─────────────────────────────────────────────

class _InterferenceIndicator extends StatelessWidget {
  final int charges;
  final int maxCharges;
  final int nextTap; // 0 = next pulse is A (cyan), 1 = B (amber)

  const _InterferenceIndicator({
    required this.charges,
    required this.maxCharges,
    required this.nextTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nextTap == 0 ? 'PULSE  A' : 'PULSE  B',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 9,
            letterSpacing: 1.5,
            color: nextTap == 0
                ? const Color(0xFF00E5FF).withValues(alpha: 0.75)
                : const Color(0xFFFFAB40).withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(maxCharges, (i) {
            final filled = i < charges;
            return Container(
              width: 14,
              height: 14,
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled
                    ? const Color(0xFF00E5FF).withValues(alpha: 0.85)
                    : const Color(0xFF00E5FF).withValues(alpha: 0.15),
                border: Border.all(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ── Tilt indicator ────────────────────────────────────────────────────────────

class _TiltIndicator extends StatelessWidget {
  /// Current gravity vector from TiltController (range roughly ±15 per axis).
  final Vector2 gravity;

  const _TiltIndicator({required this.gravity});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(60, 60),
      painter: _TiltPainter(gravity: gravity),
    );
  }
}

class _TiltPainter extends CustomPainter {
  final Vector2 gravity;
  const _TiltPainter({required this.gravity});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2 - 4;

    // Outer ring.
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..color = const Color(0x33FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Cross-hair lines.
    final hairPaint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(cx - r, cy), Offset(cx + r, cy), hairPaint);
    canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy + r), hairPaint);

    // Gravity dot — maps gravity vector to position inside circle.
    // maxMagnitude = 15 from TiltController; we scale to 80% of r.
    const maxMag = 15.0;
    final dx = (gravity.x / maxMag).clamp(-1.0, 1.0) * r * 0.80;
    final dy = (gravity.y / maxMag).clamp(-1.0, 1.0) * r * 0.80;

    // Glow behind dot.
    canvas.drawCircle(
      Offset(cx + dx, cy + dy),
      9,
      Paint()
        ..color = const Color(0x22A8C8E8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Solid dot.
    final mag = (gravity.length / maxMag).clamp(0.0, 1.0);
    final dotColor = Color.lerp(
      const Color(0x99FFFFFF),
      const Color(0xFFA8D8F0),
      mag,
    )!;
    canvas.drawCircle(Offset(cx + dx, cy + dy), 5, Paint()..color = dotColor);
  }

  @override
  bool shouldRepaint(_TiltPainter old) =>
      old.gravity.x != gravity.x || old.gravity.y != gravity.y;
}

