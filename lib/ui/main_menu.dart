import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MainMenu extends StatelessWidget {
  final VoidCallback onStart;

  const MainMenu({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A1C29), Color(0xFF12131A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              Text(
                'LISSAJOUS',
                style: GoogleFonts.spaceMono(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 8.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'descend forever',
                style: GoogleFonts.spaceMono(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.27),
                  letterSpacing: 3.0,
                ),
              ),
              const Spacer(flex: 3),
              GestureDetector(
                onTap: onStart,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFFFFA040).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.arrow_downward,
                          color: Color(0xFFFFA040), size: 16),
                      const SizedBox(width: 12),
                      Text(
                        'BEGIN DESCENT',
                        style: GoogleFonts.spaceMono(
                          fontSize: 14,
                          color: const Color(0xFFFFA040),
                          letterSpacing: 4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
