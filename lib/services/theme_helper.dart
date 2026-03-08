import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:adhan/adhan.dart';

class ThemeHelper {
  static List<Color> getBackgroundGradient(Prayer currentPrayer, bool isDark) {
    // If the system is strictly dark mode, return darker variations
    if (isDark) {
      switch (currentPrayer) {
        case Prayer.fajr:
          return [const Color(0xFF0F2027), const Color(0xFF203A43)]; // Deep dawn
        case Prayer.sunrise:
        case Prayer.dhuhr:
        case Prayer.asr:
          return [const Color(0xFF141E30), const Color(0xFF243B55)]; // Dark blue day
        case Prayer.maghrib:
          return [const Color(0xFF23074D), const Color(0xFFCC5333)]; // Dark sunset
        case Prayer.isha:
        case Prayer.none:
        default:
          return [const Color(0xFF000000), const Color(0xFF0F2027), const Color(0xFF203A43)]; // Night
      }
    } else {
      // Light / dynamic vibrant mode
      switch (currentPrayer) {
        case Prayer.fajr:
          return [const Color(0xFF4CA1AF), const Color(0xFFC4E0E5)]; // Dawn colors
        case Prayer.sunrise:
          return [const Color(0xFFFFB75E), const Color(0xFFED8F03)]; // Sunrise gold
        case Prayer.dhuhr:
          return [const Color(0xFF2980B9), const Color(0xFF6DD5FA), const Color(0xFFFFFFFF)]; // Bright blue day
        case Prayer.asr:
          return [const Color(0xFFE6D0CE), const Color(0xFF93A5CF)]; // Afternoon soft
        case Prayer.maghrib:
          return [const Color(0xFFED4264), const Color(0xFFFFEDBC)]; // Sunset orange/red
        case Prayer.isha:
        case Prayer.none:
        default:
          return [const Color(0xFF0F2027), const Color(0xFF203A43), const Color(0xFF2C5364)]; // Night sky
      }
    }
  }
}

class StarryBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.8);
    // Explicitly seed the random generator for a consistent star pattern
    final random = math.Random(42);

    for (int i = 0; i < 100; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 1.5;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
