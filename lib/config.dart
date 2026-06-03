import 'package:flutter/material.dart';

class AppConfig {
  // -- YOUR SUPABASE PROJECT CREDENTIALS --
  static const String supabaseUrl =
      'https://iqymmaevavzbvvalwlay.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlxeW1tYWV2YXZ6YnZ2YWx3bGF5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODAzOTc4NDUsImV4cCI6MjA5NTk3Mzg0NX0.EwyGltwJOaitUmCzMjkpv1My10qQypp3GParRE3LzmE';

  // Light theme
  static const Color primaryColor = Color(0xFF2C7A94);
  static const Color primaryLight = Color(0xFF4A9CB8);
  static const Color primaryDark = Color(0xFF1E5E73);
  static const Color primaryGradientStart = Color(0xFF2C7A94);
  static const Color primaryGradientEnd = Color(0xFF3DA5C4);
  static const Color accentColor = Color(0xFFFF6B6B);
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color cardColor = Colors.white; // Use Theme.of(context).colorScheme.surface in widgets for dark mode
  static const Color textPrimary = Color(0xFF1A1D21);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color textLight = Color(0xFFB0B0B5);
  static const Color glassWhite = Color(0x99FFFFFF);

  // Dark theme
  static const Color darkBg = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkCard = Color(0xFF2C2C2C);
  static const Color darkTextPrimary = Color(0xFFE8E8E8);
  static const Color darkTextSecondary = Color(0xFF999999);

  // Locales
  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ar'),
    Locale('fr'),
  ];

  // Dimensions
  static const double cardRadius = 24.0;
  static const double borderRadius = 16.0;
  static const double smallRadius = 12.0;

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: primaryColor,
        scaffoldBackgroundColor: backgroundColor,
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: cardColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(cardRadius)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(smallRadius)),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: primaryColor,
        scaffoldBackgroundColor: darkBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: darkSurface,
          foregroundColor: darkTextPrimary,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: darkCard,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(cardRadius)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: darkSurface,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(smallRadius)),
        ),
      );
}

final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier(ThemeMode.system);

final ValueNotifier<Locale> localeNotifier =
    ValueNotifier(const Locale('en'));
