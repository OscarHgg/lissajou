import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../roguelike/relic.dart';
import '../roguelike/relic_school.dart';

class RelicSelectOverlay extends StatelessWidget {
  final List<Relic> offers;
  final void Function(RelicType) onSelected;

  const RelicSelectOverlay({
    super.key,
    required this.offers,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xEE0A0A1A),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'CHOOSE A RELIC',
              style: GoogleFonts.spaceMono(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'floor cleared',
              style: GoogleFonts.spaceMono(
                fontSize: 11,
                color: Colors.white38,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 40),
            if (offers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'No relics remaining — you carry them all.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    color: Colors.white54,
                  ),
                ),
              )
            else
              ...offers.map((relic) => _RelicCard(
                    relic: relic,
                    onTap: () => onSelected(relic.type),
                  )),
            if (offers.isEmpty) ...[
              const SizedBox(height: 40),
              _GhostButton(
                label: 'CONTINUE',
                onTap: () => onSelected(offers.first.type), // unreachable but safe
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RelicCard extends StatelessWidget {
  final Relic relic;
  final VoidCallback onTap;

  const _RelicCard({required this.relic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final meta = schoolMeta[relic.school]!;
    final schoolColor = meta.color;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF12131A),
          border: Border.all(
            color: schoolColor.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.auto_awesome, color: schoolColor, size: 20),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meta.name.toUpperCase(),
                    style: GoogleFonts.spaceMono(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: schoolColor,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    relic.name,
                    style: GoogleFonts.spaceMono(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    relic.description,
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: Colors.white54,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GhostButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          label,
          style: GoogleFonts.spaceMono(
            fontSize: 13,
            color: Colors.white,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }
}
