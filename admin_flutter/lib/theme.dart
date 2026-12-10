import 'package:material_ui/material_ui.dart';

const Color kAdminBg = Color(0xFF081422);
const Color kAdminSurface = Color(0xFF0E2033);
const Color kAdminSurface2 = Color(0xFF12283D);
const Color kAdminLine = Color(0xFF23415B);
const Color kAdminAccent = Color(0xFF4CC7A5);
const Color kAdminText = Color(0xFFEAF2FA);
const Color kAdminMuted = Color(0xFF8FA6BC);
const Color kAdminDanger = Color(0xFFFF7B83);
const Color kAdminWarn = Color(0xFFFFC46B);
const Color kAdminInfo = Color(0xFF6BB8FF);

ThemeData buildAdminTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kAdminAccent,
    brightness: Brightness.dark,
  ).copyWith(
    primary: kAdminAccent,
    secondary: kAdminInfo,
    surface: kAdminSurface,
    error: kAdminDanger,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kAdminBg,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontWeight: FontWeight.w800, color: kAdminText),
      titleLarge: TextStyle(fontWeight: FontWeight.w800, color: kAdminText),
      titleMedium: TextStyle(fontWeight: FontWeight.w700, color: kAdminText),
      bodyMedium: TextStyle(color: kAdminText, height: 1.5),
      bodySmall: TextStyle(color: kAdminMuted, height: 1.5),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0D1F31),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kAdminLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kAdminLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kAdminAccent, width: 1.4),
      ),
      hintStyle: const TextStyle(color: Color(0xFF5F7890), fontSize: 13),
      labelStyle: const TextStyle(color: kAdminMuted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        side: const BorderSide(color: kAdminLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        foregroundColor: kAdminText,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0A1A2B),
      foregroundColor: kAdminText,
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF0A1A2B),
      indicatorColor: kAdminAccent.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 10.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? kAdminAccent : kAdminMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected) ? kAdminAccent : kAdminMuted,
        ),
      ),
      height: 68,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: kAdminSurface2,
      contentTextStyle: const TextStyle(color: kAdminText),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFF1B3349), thickness: 1),
    chipTheme: ChipThemeData(
      backgroundColor: kAdminSurface2,
      side: const BorderSide(color: kAdminLine),
      labelStyle: const TextStyle(fontSize: 11.5, color: kAdminText),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),
  );
}
