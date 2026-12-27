import 'package:flutter/material.dart';

const navy = Color(0xff0b1d3a),
    gold = Color(0xffc9a24b),
    ink = Color(0xff142e50),
    paper = Color(0xfff5f6f9);
ThemeData academyTheme(bool dark) {
  final colors =
      ColorScheme.fromSeed(
        seedColor: navy,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? gold : navy,
        secondary: gold,
        onSecondary: navy,
        onPrimary: dark ? navy : Colors.white,
        secondaryContainer: dark ? ink : const Color(0xfff7ebcf),
        onSecondaryContainer: dark ? gold : navy,
        surface: dark ? navy : Colors.white,
        onSurface: dark ? Colors.white : navy,
      );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Cairo',
    colorScheme: colors,
    scaffoldBackgroundColor: dark ? const Color(0xff071426) : paper,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.secondaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.onSurfaceVariant,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.secondaryContainer,
      selectedIconTheme: IconThemeData(color: colors.onSecondaryContainer),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: TextStyle(fontFamily: 'Cairo', color: Colors.white),
      actionTextColor: gold,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border,
      enabledBorder: border,
      filled: true,
      fillColor: colors.surface,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: gold,
        foregroundColor: navy,
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}
