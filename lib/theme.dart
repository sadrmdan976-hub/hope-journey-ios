import 'package:material_ui/material_ui.dart';

const Color kBg = Color(0xFF07101D);
const Color kBgSoft = Color(0xFF0D1928);
const Color kCard = Color(0xFF102033);
const Color kLine = Color(0xFF1E3550);
const Color kBlue = Color(0xFF7CC7FF);
const Color kBlueStrong = Color(0xFF1E6FD9);
const Color kGold = Color(0xFFC99B3F);
const Color kMuted = Color(0xFF9FB3C8);
const Color kMuted2 = Color(0xFF6B829A);
const Color kText = Color(0xFFE8F1FA);
const Color kDanger = Color(0xFFFF8A8A);

ThemeData buildHopeTheme() {
  const scheme = ColorScheme.dark(
    primary: kBlue,
    onPrimary: Color(0xFF03111E),
    secondary: kGold,
    onSecondary: Color(0xFF1D1403),
    surface: kCard,
    onSurface: kText,
    error: kDanger,
    onError: Color(0xFF2B0808),
    outline: kLine,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBg,
      foregroundColor: kText,
      elevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kBgSoft,
      indicatorColor: kBlueStrong.withValues(alpha: 0.28),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, color: kMuted),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected) ? kBlue : kMuted2,
          size: 24,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kBgSoft,
      hintStyle: const TextStyle(color: kMuted2, fontSize: 14),
      labelStyle: const TextStyle(color: kMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kBlue, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kDanger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kDanger),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kBlueStrong,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kBlue,
        side: const BorderSide(color: kLine),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: kCard,
      contentTextStyle: TextStyle(color: kText),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(color: kLine, thickness: 1),
  );
}

BoxDecoration hopeCardDecoration({Color? color, Color? border, double radius = 18}) {
  return BoxDecoration(
    color: color ?? kCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border ?? kLine),
  );
}

TextStyle mutedStyle({double size = 13, Color color = kMuted, FontWeight? weight}) {
  return TextStyle(fontSize: size, color: color, fontWeight: weight);
}
