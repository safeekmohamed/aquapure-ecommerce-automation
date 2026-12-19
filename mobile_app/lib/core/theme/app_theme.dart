import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// AquaPure Ocean Blue & Crisp White Commercial Theme:
/// - Primary Brand & Accent: Vibrant Ocean Blue (`#0284C7`) & Sky Cyan (`#0EA5E9`)
/// - Dark Header / Dealer / Contrast Surfaces: Deep Slate Navy (`#0F172A`)
/// - Primary CTA / Add to Cart: Crisp Ocean Blue (`#0284C7`)
/// - Cart / Checkout Accent: Vibrant Amber-Orange (`#F97316`)
/// - Page Canvas: Clean Cool Snow (`#F8FAFC`)
/// - Cards: Pure White (`#FFFFFF`) with `#E2E8F0` borders
/// - Text: Deep Slate (`#0F172A`) & Slate Grey (`#475569`)
class AppTheme {
  AppTheme._();

  static const Color aquaPrimary = Color(0xFF0284C7); // Vibrant Ocean Blue
  static const Color aquaAccent = Color(0xFF0EA5E9); // Sky Cyan
  static const Color aquaDeep = Color(0xFF0369A1); // Deep Ocean Blue
  static const Color aquaMint = Color(0xFF38BDF8); // Light Sky Cyan for Dark Mode
  static const Color lavenderTint = Color(0xFFE0F2FE); // Soft Ice Blue Tint
  static const Color brandYellow = Color(0xFF0284C7); // Crisp Ocean Blue CTA
  static const Color ctaOrange = Color(0xFFF97316); // Vibrant Amber-Orange Cart/Checkout
  static const Color accentAmber = Color(0xFFF59E0B); // Warm Amber Accent
  static const Color successGreen = Color(0xFF16A34A); // Fresh Emerald Success

  static const Color lightBg = Color(0xFFF8FAFC); // Clean Cool Snow
  static const Color lightBorder = Color(0xFFE2E8F0); // Crisp Slate Border
  static const Color lightTextPrimary = Color(0xFF0F172A); // Deep Slate
  static const Color lightTextSecondary = Color(0xFF475569); // Slate Grey

  static const Color darkBgStart = Color(0xFF0F172A); // Deep Slate Navy
  static const Color darkBgEnd = Color(0xFF1E293B); // Elevated Slate Navy
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F172A), Color(0xFF0284C7)],
  );

  static TextTheme _buildTextTheme(TextTheme base, {required bool isDark}) {
    final jakarta = GoogleFonts.plusJakartaSansTextTheme(base);
    final primaryColor = isDark ? darkTextPrimary : lightTextPrimary;
    final secondaryColor = isDark ? darkTextSecondary : lightTextSecondary;

    return jakarta
        .apply(bodyColor: primaryColor, displayColor: primaryColor)
        .copyWith(
          headlineLarge: GoogleFonts.poppins(
            textStyle: jakarta.headlineLarge,
            color: primaryColor,
          ),
          headlineMedium: GoogleFonts.poppins(
            textStyle: jakarta.headlineMedium,
            color: primaryColor,
          ),
          headlineSmall: GoogleFonts.poppins(
            textStyle: jakarta.headlineSmall,
            color: primaryColor,
          ),
          titleLarge: GoogleFonts.poppins(
            textStyle: jakarta.titleLarge,
            color: primaryColor,
          ),
          bodySmall: jakarta.bodySmall?.copyWith(color: secondaryColor),
          labelSmall: jakarta.labelSmall?.copyWith(color: secondaryColor),
        );
  }

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: aquaPrimary,
        brightness: Brightness.light,
        primary: aquaPrimary,
        secondary: aquaAccent,
        tertiary: ctaOrange,
        surface: Colors.white,
        onSurface: lightTextPrimary,
      ),
      scaffoldBackgroundColor: lightBg,
    );

    final textTheme = _buildTextTheme(base.textTheme, isDark: false);

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: _buildTextTheme(base.primaryTextTheme, isDark: false),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: aquaPrimary, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: aquaPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: lavenderTint,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? aquaPrimary : lightTextSecondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? aquaPrimary : lightTextSecondary,
          );
        }),
      ),
    );
  }

  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: aquaMint,
        brightness: Brightness.dark,
        primary: aquaMint,
        secondary: aquaPrimary,
        tertiary: ctaOrange,
        surface: darkBgEnd,
        onSurface: darkTextPrimary,
        onSurfaceVariant: darkTextSecondary,
      ),
      scaffoldBackgroundColor: darkBgStart,
    );

    final textTheme = _buildTextTheme(base.textTheme, isDark: true);

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: _buildTextTheme(base.primaryTextTheme, isDark: true),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBgEnd,
        foregroundColor: darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: darkBgEnd,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkBgStart,
        labelStyle: const TextStyle(color: darkTextSecondary),
        hintStyle: const TextStyle(color: darkTextSecondary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: aquaMint, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: aquaPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkBgEnd,
        indicatorColor: aquaPrimary.withValues(alpha: 0.25),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? aquaMint : darkTextSecondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? aquaMint : darkTextSecondary,
          );
        }),
      ),
    );
  }
}
