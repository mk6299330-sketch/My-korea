import 'package:flutter/material.dart';

class AppLaunchScreen extends StatelessWidget {
  final bool isFadingOut;

  const AppLaunchScreen({
    super.key,
    required this.isFadingOut,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: isFadingOut,
      child: AnimatedOpacity(
        opacity: isFadingOut ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: Container(
          color: const Color(0xFFF8FAFC),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 104,
                height: 104,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/hero_profile.webp',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text('🇰🇷', style: TextStyle(fontSize: 46)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'My Korea',
                style: TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '나의 한국 · Korean Learning',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Color(0xFF334155),
                  backgroundColor: Color(0xFFE2E8F0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
