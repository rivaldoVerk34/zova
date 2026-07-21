import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ZovaColors {
  // Couleurs principales
  static const primary     = Color(0xFF7B4DFF);
  static const primaryDark = Color(0xFF5B2FDF);
  static const secondary   = Color(0xFFFF4D8D);
  static const accent      = Color(0xFF00F0C8);
  static const gold        = Color(0xFFFFD166);

  // Backgrounds dark
  static const bg1 = Color(0xFF0A0A0F);
  static const bg2 = Color(0xFF111118);
  static const bg3 = Color(0xFF1A1A24);
  static const bg4 = Color(0xFF22222F);

  // Backgrounds light
  static const bgLight1 = Color(0xFFF5F5F7);
  static const bgLight2 = Color(0xFFFFFFFF);
  static const bgLight3 = Color(0xFFF0F0F5);

  // Text dark
  static const text1Dark = Color(0xFFF0F0FA);
  static const text2Dark = Color(0xFF9898B8);
  static const text3Dark = Color(0xFF5A5A7A);

  // Text light
  static const text1Light = Color(0xFF0A0A0F);
  static const text2Light = Color(0xFF5A5A7A);
  static const text3Light = Color(0xFF9898B8);

  // Semantic
  static const success = Color(0xFF00C48C);
  static const error   = Color(0xFFFF4757);
  static const warning = Color(0xFFFFD166);
  static const info    = Color(0xFF0095FF);

  // Gradients
  static const gradientPrimary = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradientAccent = LinearGradient(
    colors: [accent, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradientDark = LinearGradient(
    colors: [bg1, bg3],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class ZovaTheme {
  static ThemeData dark() {
    return ThemeData(
      useMaterial3:   true,
      brightness:     Brightness.dark,
      scaffoldBackgroundColor: ZovaColors.bg1,
      colorScheme: const ColorScheme.dark(
        primary:    ZovaColors.primary,
        secondary:  ZovaColors.secondary,
        surface:    ZovaColors.bg2,
        error:      ZovaColors.error,
        onPrimary:  Colors.white,
        onSecondary: Colors.white,
        onSurface:  ZovaColors.text1Dark,
      ),
      textTheme: _buildTextTheme(ZovaColors.text1Dark, ZovaColors.text2Dark),
      appBarTheme: const AppBarTheme(
        backgroundColor:    ZovaColors.bg1,
        foregroundColor:    ZovaColors.text1Dark,
        elevation:          0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarBrightness: Brightness.dark,
          statusBarColor:      Colors.transparent,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: ZovaColors.bg2,
        selectedItemColor:   ZovaColors.primary,
        unselectedItemColor: ZovaColors.text3Dark,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      cardTheme: CardTheme(
        color:        ZovaColors.bg2,
        elevation:    0,
        shape:        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side:         const BorderSide(color: ZovaColors.bg4, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled:      true,
        fillColor:   ZovaColors.bg3,
        border:      OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: ZovaColors.bg4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: ZovaColors.bg4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: ZovaColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: ZovaColors.error),
        ),
        hintStyle:        const TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
        labelStyle:       const TextStyle(color: ZovaColors.text2Dark, fontSize: 12),
        contentPadding:   const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ZovaColors.primary,
          foregroundColor: Colors.white,
          minimumSize:     const Size(double.infinity, 52),
          shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation:       0,
          textStyle:       const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(color: ZovaColors.bg4, thickness: 1),
      extensions: [ZovaThemeExtension.dark()],
    );
  }

  static ThemeData light() {
    return ThemeData(
      useMaterial3:   true,
      brightness:     Brightness.light,
      scaffoldBackgroundColor: ZovaColors.bgLight1,
      colorScheme: const ColorScheme.light(
        primary:    ZovaColors.primary,
        secondary:  ZovaColors.secondary,
        surface:    ZovaColors.bgLight2,
        error:      ZovaColors.error,
        onPrimary:  Colors.white,
        onSurface:  ZovaColors.text1Light,
      ),
      textTheme: _buildTextTheme(ZovaColors.text1Light, ZovaColors.text2Light),
      appBarTheme: const AppBarTheme(
        backgroundColor: ZovaColors.bgLight2,
        foregroundColor: ZovaColors.text1Light,
        elevation:       0,
        scrolledUnderElevation: 0.5,
      ),
      cardTheme: CardTheme(
        color:     ZovaColors.bgLight2,
        elevation: 0,
        shape:     RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ZovaColors.text3Light.withOpacity(0.15)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled:    true,
        fillColor: ZovaColors.bgLight3,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   BorderSide(color: ZovaColors.text3Light.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   BorderSide(color: ZovaColors.text3Light.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   const BorderSide(color: ZovaColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ZovaColors.primary,
          foregroundColor: Colors.white,
          minimumSize:     const Size(double.infinity, 52),
          shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation:       0,
        ),
      ),
      extensions: [ZovaThemeExtension.light()],
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge:  GoogleFonts.syne(fontSize: 48, fontWeight: FontWeight.w800, color: primary, letterSpacing: -2),
      displayMedium: GoogleFonts.syne(fontSize: 36, fontWeight: FontWeight.w800, color: primary, letterSpacing: -1.5),
      displaySmall:  GoogleFonts.syne(fontSize: 28, fontWeight: FontWeight.w700, color: primary, letterSpacing: -1),
      headlineLarge: GoogleFonts.syne(fontSize: 24, fontWeight: FontWeight.w700, color: primary, letterSpacing: -0.5),
      headlineMedium: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w700, color: primary),
      headlineSmall:  GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w600, color: primary),
      titleLarge:   GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w600, color: primary),
      titleMedium:  GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w500, color: primary),
      titleSmall:   GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500, color: secondary),
      bodyLarge:    GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w400, color: primary, height: 1.6),
      bodyMedium:   GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w400, color: primary, height: 1.5),
      bodySmall:    GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w400, color: secondary, height: 1.4),
      labelLarge:   GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
      labelMedium:  GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500, color: secondary),
      labelSmall:   GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w500, color: secondary),
    );
  }
}

@immutable
class ZovaThemeExtension extends ThemeExtension<ZovaThemeExtension> {
  final Color cardBorder;
  final Color inputBg;
  final Color shimmerBase;
  final Color shimmerHighlight;

  const ZovaThemeExtension._({
    required this.cardBorder,
    required this.inputBg,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  ZovaThemeExtension.dark() : this._(
    cardBorder:       ZovaColors.bg4,
    inputBg:          ZovaColors.bg3,
    shimmerBase:      ZovaColors.bg3,
    shimmerHighlight: ZovaColors.bg4,
  );

  ZovaThemeExtension.light() : this._(
    cardBorder:       Color(0xFFE5E5EA),
    inputBg:          Color(0xFFF0F0F5),
    shimmerBase:      Color(0xFFE5E5EA),
    shimmerHighlight: Color(0xFFF5F5F7),
  );

  @override
  ZovaThemeExtension copyWith({Color? cardBorder, Color? inputBg, Color? shimmerBase, Color? shimmerHighlight}) {
    return ZovaThemeExtension._(
      cardBorder:       cardBorder       ?? this.cardBorder,
      inputBg:          inputBg          ?? this.inputBg,
      shimmerBase:      shimmerBase      ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  ZovaThemeExtension lerp(ZovaThemeExtension? other, double t) {
    if (other is! ZovaThemeExtension) return this;
    return ZovaThemeExtension._(
      cardBorder:       Color.lerp(cardBorder, other.cardBorder, t)!,
      inputBg:          Color.lerp(inputBg, other.inputBg, t)!,
      shimmerBase:      Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}
