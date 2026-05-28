import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ── Exact colours from Android colors.xml ──────────────────────────────────
const kYellow       = Color(0xFFFFD600);
const kDark         = Color(0xFF111111);

// Dark mode
const kSurface      = Color(0xFF1E1E1E);
const kSurfaceVar   = Color(0xFF252525);
const kBorder       = Color(0xFF2A2A2A);
const kDivider      = Color(0xFF1F1F1F);
const kTextPrimary  = Color(0xFFFFFFFF);
const kTextSecondary= Color(0xFF888888);
const kTextHint     = Color(0xFF555555);
const kBtnSecBg     = Color(0xFF1E1E1E);   // colorButtonSecondaryBg dark
const kBtnSecText   = kYellow;             // colorButtonSecondaryText dark
const kBtnTerText   = Color(0xFFFFFFFF);   // colorButtonTertiaryText dark

// Light mode
const kLightBg          = Color(0xFFF5F5F0);
const kLightSurface     = Color(0xFFFFFFFF);
const kLightSurfaceVar  = Color(0xFFEEEDE8);
const kLightBorder      = Color(0xFFDDDDD8);
const kLightDivider     = Color(0xFFE0E0DA);
const kLightText        = Color(0xFF111111);
const kLightTextSecondary=Color(0xFF666666);
const kLightTextHint    = Color(0xFFAAAAAA);
const kLightBtnSecBg    = Color(0xFFEEEDE8);
const kLightBtnSecText  = Color(0xFF111111);
const kLightBtnTerText  = Color(0xFF333333);

// ── Input field decoration matching Android input_bg_dark ──────────────────
InputDecoration spotjaInput({
  required String hint,
  String? label,
  Widget? prefix,
  bool isDark = true,
}) {
  final bg     = isDark ? kSurface    : kLightSurface;
  final border = isDark ? kBorder     : kLightBorder;
  final hintC  = isDark ? kTextHint   : kLightTextHint;
  final textC  = isDark ? kTextPrimary: kLightText;
  return InputDecoration(
    hintText: hint,
    labelText: label,
    prefixIcon: prefix,
    filled: true,
    fillColor: bg,
    hintStyle: TextStyle(color: hintC),
    labelStyle: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: kYellow),
    ),
  );
}

// ── Section label style  (uppercase yellow, like Android "BUSINESS NAME") ──
TextStyle sectionLabel() => const TextStyle(
  color: kYellow,
  fontSize: 11,
  fontWeight: FontWeight.bold,
  letterSpacing: 1.5,
);

ThemeData buildDarkTheme() => ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: kDark,
  colorScheme: const ColorScheme.dark(
    primary: kYellow, onPrimary: kDark,
    surface: kSurface, onSurface: kTextPrimary,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: kDark, foregroundColor: kTextPrimary, elevation: 0,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: kDark,
      statusBarIconBrightness: Brightness.light,
    ),
  ),
  dividerColor: kDivider,
  elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
    backgroundColor: kYellow, foregroundColor: kDark,
    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 0.4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    elevation: 0,
  )),
  inputDecorationTheme: InputDecorationTheme(
    filled: true, fillColor: kSurface,
    hintStyle: const TextStyle(color: kTextHint),
    labelStyle: const TextStyle(color: kTextSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kBorder)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kBorder)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kYellow)),
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: kTextPrimary),
    bodyMedium: TextStyle(color: kTextPrimary),
  ),
);

ThemeData buildLightTheme() => ThemeData(
  brightness: Brightness.light,
  scaffoldBackgroundColor: kLightBg,
  colorScheme: const ColorScheme.light(
    primary: kYellow, onPrimary: kDark,
    surface: kLightSurface, onSurface: kLightText,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: kLightBg, foregroundColor: kLightText, elevation: 0,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: kLightBg,
      statusBarIconBrightness: Brightness.dark,
    ),
  ),
  dividerColor: kLightDivider,
  elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
    backgroundColor: kYellow, foregroundColor: kDark,
    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 0.4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    elevation: 0,
  )),
  inputDecorationTheme: InputDecorationTheme(
    filled: true, fillColor: kLightSurface,
    hintStyle: const TextStyle(color: kLightTextHint),
    labelStyle: const TextStyle(color: kLightTextSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kLightBorder)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kLightBorder)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kYellow)),
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: kLightText),
    bodyMedium: TextStyle(color: kLightText),
  ),
);
