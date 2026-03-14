import 'package:flutter/material.dart';

class IndiagramTheme {
  // Brand Colors
  static const Color saffron = Color(0xFFFFB703);
  static const Color teal = Color(0xFF2EC4B6);

  static const Color purple = Color(0xFF3B1D5A);
  static const Color background = Color(0xFF090013);
  static const Color surface = Color(0xFF14001F);

  static const Color neutralWhite = Color(0xFFFFFFFF);
  static const Color neutralBlack = Color(0xFF000000);
  static const Color neutralGrey = Color(0xFF9E9E9E);

  static const Color overlayBlack87 = Color(0xDD000000);
  static const Color overlayBlack54 = Color(0x8A000000);
  static const Color overlayBlack45 = Color(0x73000000);
  static const Color overlayBlack26 = Color(0x42000000);

  static const Color overlayWhite70 = Color(0xB3FFFFFF);
  static const Color overlayWhite54 = Color(0x8AFFFFFF);
  static const Color overlayWhite30 = Color(0x4DFFFFFF);
  static const Color overlayWhite24 = Color(0x3DFFFFFF);

  static const Color textMain = neutralWhite;
  static const Color textSoft = Color(0xFFB8B3C7);

  static const Color error = Color(0xFFEF4444);

  static ThemeData dark = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.dark(
      primary: saffron,
      secondary: teal,
      surface: surface,
      error: error,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      elevation: 0,
      iconTheme: IconThemeData(color: textMain),
      titleTextStyle: TextStyle(
        color: textMain,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    iconTheme: const IconThemeData(
      color: textMain,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: textMain),
      bodyMedium: TextStyle(color: textMain),
      bodySmall: TextStyle(color: textSoft),
      labelLarge: TextStyle(
        color: textMain,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 8,
      shadowColor: overlayBlack87,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: saffron,
        foregroundColor: neutralBlack,
        padding: const EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          letterSpacing: .3,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      hintStyle: const TextStyle(color: textSoft),
    ),
    dividerTheme: DividerThemeData(
      color: purple.withOpacity(.4),
      thickness: .8,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: background,
      selectedItemColor: saffron,
      unselectedItemColor: textSoft,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surface,
      modalBackgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: surface,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: surface,
      contentTextStyle: TextStyle(color: textMain),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
