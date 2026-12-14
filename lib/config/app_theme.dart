import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  static const double pagePadding = 24;
  static const double contentSpacing = 16;

  static const Color _primary = Color(0xFF2563EB);
  static const Color _background = Color(0xFFF8FAFC);
  static const Color _foreground = Color(0xFF172033);
  static const Color _mutedForeground = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _primaryContainer = Color(0xFFE8EEFF);

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _primary,
      surface: _background,
    ),
    scaffoldBackgroundColor: _background,
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0.5,
      shadowColor: _foreground.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _border),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: _background,
      foregroundColor: _foreground,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: _foreground,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        color: _foreground,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      headlineSmall: TextStyle(
        color: _foreground,
        fontSize: 23,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        color: _foreground,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        color: _foreground,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: TextStyle(
        color: _foreground,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelLarge: TextStyle(
        color: _foreground,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: TextStyle(color: _foreground, fontSize: 16, height: 1.5),
      bodyMedium: TextStyle(color: _mutedForeground, fontSize: 14, height: 1.5),
      bodySmall: TextStyle(color: _mutedForeground, fontSize: 12, height: 1.4),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: _primaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      height: 72,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    ),
  );
}
