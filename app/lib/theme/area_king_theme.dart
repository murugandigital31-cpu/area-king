import 'package:material_ui/material_ui.dart';

/// Approved Matte Obsidian + Molten Gold design tokens for Area King.
class AreaKingColors {
  static const Color obsidian = Color(0xFF0B0B0A);
  static const Color surface = Color(0xFF141412);
  static const Color glass = Color(0xD4161614);
  static const Color glassStrong = Color(0xEB10100E);
  static const Color gold = Color(0xFFF5BA18);
  static const Color goldBright = Color(0xFFFFD95E);
  static const Color goldDeep = Color(0xFFC98206);
  static const Color goldSoft = Color(0x26F5BA18);
  static const Color danger = Color(0xFFE5484D);
  static const Color success = Color(0xFF46C97A);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB5B2A8);
  static const Color textMuted = Color(0xFF7E7C74);
  static const Color hairline = Color(0x18FFFFFF);
  static const Color hairlineGold = Color(0x59F5BA18);
}

class AreaKingTheme {
  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AreaKingColors.obsidian,
      colorScheme: const ColorScheme.dark(
        primary: AreaKingColors.gold,
        onPrimary: Color(0xFF100F0B),
        secondary: AreaKingColors.goldBright,
        surface: AreaKingColors.surface,
        onSurface: AreaKingColors.textPrimary,
        error: AreaKingColors.danger,
      ),
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 31,
          fontWeight: FontWeight.w700,
          height: 1.12,
          letterSpacing: -0.6,
          color: AreaKingColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: AreaKingColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AreaKingColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AreaKingColors.textSecondary,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: AreaKingColors.textMuted,
        ),
      ),
    );
  }
}
