import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LevelCompleteOverlay extends StatelessWidget {
  final String levelName;
  final double elapsedSeconds;
  final int stars; // 1–3
  final VoidCallback onRetry;
  final VoidCallback? onNext; // null if no next level

  const LevelCompleteOverlay({
    super.key,
    required this.levelName,
    required this.elapsedSeconds,
    required this.stars,
    required this.onRetry,
    this.onNext,
  });

  String _formatTime(double s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).floor().toString().padLeft(2, '0');
    final d = ((s * 10) % 10).floor().toString();
    return '$m:$sec.$d';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: 1.0,
      duration: const Duration(milliseconds: 400),
      child: Container(
        color: const Color(0xCC0A0A0F),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                levelName.toUpperCase(),
                style: GoogleFonts.spaceMono(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.5),
                  letterSpacing: 3.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _formatTime(elapsedSeconds),
                style: GoogleFonts.spaceMono(
                  fontSize: 32,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _StarRow(stars: stars),
              const SizedBox(height: 36),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OutlineButton(label: 'RETRY', onTap: onRetry),
                  if (onNext != null) ...[
                    const SizedBox(width: 16),
                    _FilledButton(label: 'NEXT LEVEL', onTap: onNext!),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  final int stars;
  const _StarRow({required this.stars});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final filled = i < stars;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Icon(
            filled ? Icons.star : Icons.star_border,
            color: filled ? const Color(0xFF00E5FF) : const Color(0xFF2A2F45),
            size: 28,
          ),
        );
      }),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 1),
        ),
        child: Text(
          label,
          style: GoogleFonts.spaceMono(
            fontSize: 12,
            color: Colors.white,
            letterSpacing: 2.0,
          ),
        ),
      ),
    );
  }
}

class _FilledButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _FilledButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: const Color(0xFF00695C),
        child: Text(
          label,
          style: GoogleFonts.spaceMono(
            fontSize: 12,
            color: Colors.white,
            letterSpacing: 2.0,
          ),
        ),
      ),
    );
  }
}
