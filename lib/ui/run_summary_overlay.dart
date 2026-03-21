import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../roguelike/relic.dart';

class RunSummaryOverlay extends StatelessWidget {
  final int floorsCleared;
  final List<RelicType> relicsCollected;
  final VoidCallback onNewRun;
  final VoidCallback onMainMenu;

  const RunSummaryOverlay({
    super.key,
    required this.floorsCleared,
    required this.relicsCollected,
    required this.onNewRun,
    required this.onMainMenu,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xEE0A0A1A),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'RUN OVER',
                style: GoogleFonts.spaceMono(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 6,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                floorsCleared == 0
                    ? 'fell on the first floor'
                    : 'cleared $floorsCleared floor${floorsCleared == 1 ? '' : 's'}',
                style: GoogleFonts.spaceMono(
                  fontSize: 13,
                  color: Colors.white38,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 40),
              // Depth badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'DEPTH',
                      style: GoogleFonts.spaceMono(
                        fontSize: 10,
                        color: Colors.white38,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$floorsCleared',
                      style: GoogleFonts.spaceMono(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00E5FF),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // Relics collected
              if (relicsCollected.isNotEmpty) ...[
                Text(
                  'RELICS COLLECTED',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    color: Colors.white38,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 12),
                ...relicsCollected.map((r) {
                  final relic = relicFor(r);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: Color(0xFF00E5FF), size: 12),
                        const SizedBox(width: 8),
                        Text(
                          relic.name,
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            color: Colors.white70,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 32),
              ] else ...[
                Text(
                  'no relics collected',
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: Colors.white24,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 32),
              ],
              // Buttons
              GestureDetector(
                onTap: onNewRun,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.12),
                  child: Text(
                    'NEW RUN',
                    style: GoogleFonts.spaceMono(
                      fontSize: 14,
                      color: const Color(0xFF00E5FF),
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onMainMenu,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    'MAIN MENU',
                    style: GoogleFonts.spaceMono(
                      fontSize: 13,
                      color: Colors.white54,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
