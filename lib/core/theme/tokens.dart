import 'package:flutter/material.dart';

class AppColors {
  // Core Backgrounds
  static const Color bg0 = Color(0xFF0D1216); // App background (almost black)
  static const Color bg1 = Color(0xFF171C21); // Panels (dark gray)
  static const Color bg2 = Color(0xFF232931); // Cards / elevated surfaces
  static const Color stroke = Color(0x1AFFFFFF); // Subtle white borders (10% opacity)
  
  // Text
  static const Color textPrimary = Color(0xFFF5F5F7); // Near white
  static const Color textSecondary = Color(0xFFA1A1A6); // Gray
  static const Color textTertiary = Color(0xFF6E6E73); // Dim gray
  
  // Accent
  static const Color accent = Color(0xFF0068FF); // Primary blue
  static const Color accentGlow = Color(0x330068FF); // 20% opacity accent
  
  // Status
  static const Color danger = Color(0xFFFF453A);
  static const Color warning = Color(0xFFFF9F0A);
  static const Color success = Color(0xFF32D74B);
  
  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0068FF), Color(0xFF00C7FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppText {
  static const String fontFamily = 'Inter'; // Assuming Inter is available or default

  static TextStyle h1 = const TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    fontFamily: fontFamily,
  );

  static TextStyle h2 = const TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFamily: fontFamily,
  );

  static TextStyle body = const TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
    fontFamily: fontFamily,
  );

  static TextStyle caption = const TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
    fontFamily: fontFamily,
  );
}

class AppSpacing {
  static const double s4 = 4.0;
  static const double s8 = 8.0;
  static const double s12 = 12.0;
  static const double s16 = 16.0;
  static const double s20 = 20.0;
  static const double s24 = 24.0;
}

class AppRadius {
  static const double r4 = 4.0;
  static const double r8 = 8.0;
  static const double r12 = 12.0;
  static const double r14 = 14.0;
  static const double r16 = 16.0;
  static const double r20 = 20.0;
  static const double r24 = 24.0;
}
