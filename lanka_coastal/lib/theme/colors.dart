import 'package:flutter/material.dart';

class AppColors {
  // Brand Main Colors
  static const Color primary = Color(0xFF005D90); // Ocean Blue
  static const Color primaryContainer = Color(0xFF0077B6);
  static const Color secondary = Color(0xFF00677D); // Turquoise
  static const Color secondaryContainer = Color(0xFF50D9FE);
  static const Color tertiary = Color(0xFF65583F);
  static const Color tertiaryContainer = Color(0xFF7E7056);

  // Brand Accent Action Color
  static const Color coral = Color(0xFFFF7F50); // Coral CTA

  // Background and Surfaces
  static const Color background = Color(0xFFF7F9FB);
  static const Color surface = Color(0xFFF7F9FB);
  static const Color surfaceDim = Color(0xFFD8DADC);
  static const Color surfaceBright = Color(0xFFF7F9FB);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF2F4F6);
  static const Color surfaceContainer = Color(0xFFECEEF0);
  static const Color surfaceContainerHigh = Color(0xFFE6E8EA);
  static const Color surfaceContainerHighest = Color(0xFFE0E3E5);

  // Text / Content Colors
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onBackground = Color(0xFF191C1E);
  static const Color onSurface = Color(0xFF191C1E);
  static const Color onSurfaceVariant = Color(0xFF404850);
  static const Color outline = Color(0xFF707881);
  static const Color outlineVariant = Color(0xFFBFC7D1);

  // Errors
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  // Additional Fixed Colors
  static const Color primaryFixed = Color(0xFFCDE5FF);
  static const Color primaryFixedDim = Color(0xFF94CCFF);
  static const Color onPrimaryFixed = Color(0xFF001D32);
  static const Color onPrimaryFixedVariant = Color(0xFF004B74);
  
  static const Color secondaryFixed = Color(0xFFB3EBFF);
  static const Color secondaryFixedDim = Color(0xFF4CD6FB);
  static const Color onSecondaryFixed = Color(0xFF001F27);
  static const Color onSecondaryFixedVariant = Color(0xFF004E5F);
  
  static const Color tertiaryFixed = Color(0xFFF3E0C0); // Sandy Beige
  static const Color tertiaryFixedDim = Color(0xFFD6C4A6);
  static const Color onTertiaryFixed = Color(0xFF231A07);
  static const Color onTertiaryFixedVariant = Color(0xFF51452E);

  // Helper Gradients
  static const LinearGradient sunriseGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x1A191C1E),
      Color(0x66191C1E),
    ],
  );

  static const LinearGradient oceanGlowGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x0D00B4D8),
      Color(0x4DF4E1C1),
    ],
  );
}
