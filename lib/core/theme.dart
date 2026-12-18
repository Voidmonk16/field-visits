import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const teal = Color(0xff00574f);
const ink = Color(0xff142824);
const muted = Color(0xff526965);
const canvas = Color(0xfff5f8f7);
const line = Color(0xffdfe9e6);

const systemBars = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);

const _border = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(14)),
  borderSide: BorderSide(color: Color(0xffafc5bf)),
);

abstract final class SyncColors {
  static const pending = Color(0xFF824500);
  static const syncing = Color(0xFF174DA5);
  static const synced = Color(0xFF006443);
  static const failed = Color(0xFFAB2132);
}

const _buttonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.square(48)),
);

final fieldVisitsTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: teal,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    primaryContainer: const Color(0xffd8f3eb),
    onPrimaryContainer: teal,
  ),
  scaffoldBackgroundColor: canvas,
  dividerColor: line,
  dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
  materialTapTargetSize: MaterialTapTargetSize.padded,
  visualDensity: VisualDensity.standard,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  textButtonTheme: const TextButtonThemeData(style: _buttonStyle),
  iconButtonTheme: const IconButtonThemeData(style: _buttonStyle),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    enabledBorder: _border,
    border: _border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
      borderSide: BorderSide(color: teal, width: 2),
    ),
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: canvas,
    foregroundColor: ink,
    scrolledUnderElevation: 0,
    systemOverlayStyle: systemBars,
    centerTitle: false,
    titleSpacing: 20,
    titleTextStyle: TextStyle(
      color: ink,
      fontSize: 22,
      letterSpacing: -.6,
      fontWeight: FontWeight.w800,
    ),
  ),
);
