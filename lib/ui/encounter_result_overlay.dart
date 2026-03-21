import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../roguelike/relic.dart';

class EncounterResultOverlay extends StatelessWidget {
  final RelicType reward;
  final VoidCallback onDescend;

  const EncounterResultOverlay({
    super.key,
    required this.reward,
    required this.onDescend,
  });

  @override
  Widget build(BuildContext context) {
    final relic = relicFor(reward);
    return Container(
      color: const Color(0xEE0A0500),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'ENCOUNTER CLEARED',
              style: GoogleFonts.spaceMono(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFFFA040),
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'relic awarded',
              style: GoogleFonts.spaceMono(
                fontSize: 11,
                color: Colors.white38,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 40),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0A00),
                border: Border.all(
                  color: const Color(0xFFFFA040).withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome,
                      color: Color(0xFFFFA040), size: 24),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          relic.name,
                          style: GoogleFonts.spaceMono(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFFFA040),
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          relic.description,
                          style: GoogleFonts.spaceMono(
                            fontSize: 10,
                            color: Colors.white60,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
            GestureDetector(
              onTap: onDescend,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 40, vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFFFA040).withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  'DESCEND',
                  style: GoogleFonts.spaceMono(
                    fontSize: 14,
                    color: const Color(0xFFFFA040),
                    letterSpacing: 4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
