import 'package:flutter/material.dart';

/// Warm greys without an accent color: the only color in the app belongs to
/// the projects.
class _Palette {
  const _Palette({
    required this.page,
    required this.sidebar,
    required this.raised,
    required this.hover,
    required this.line,
    required this.ink,
    required this.muted,
    required this.error,
  });

  static const light = _Palette(
    page: Color(0xFFFFFFFF),
    sidebar: Color(0xFFF7F6F3),
    raised: Color(0xFFFFFFFF),
    hover: Color(0xFFF1EFEB),
    line: Color(0xFFE5E2DC),
    ink: Color(0xFF2B2926),
    muted: Color(0xFF6F6B64),
    error: Color(0xFFB3382C),
  );

  static const dark = _Palette(
    page: Color(0xFF1F1E1D),
    sidebar: Color(0xFF181716),
    raised: Color(0xFF272624),
    hover: Color(0xFF2C2A28),
    line: Color(0xFF393733),
    ink: Color(0xFFECE9E2),
    muted: Color(0xFFA19C92),
    error: Color(0xFFF08A7E),
  );

  final Color page;
  final Color sidebar;
  final Color raised;
  final Color hover;
  final Color line;
  final Color ink;
  final Color muted;
  final Color error;
}

/// Where to find each color: `surface` is the page, `surfaceContainer` the
/// sidebar and quiet blocks, `surfaceContainerHigh` dialogs and menus,
/// `surfaceContainerHighest` hovered or selected items.
ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.light ? _Palette.light : _Palette.dark;
  final colors = ColorScheme(
    brightness: brightness,
    primary: p.ink,
    onPrimary: p.page,
    primaryContainer: p.hover,
    onPrimaryContainer: p.ink,
    secondary: p.muted,
    onSecondary: p.page,
    secondaryContainer: p.hover,
    onSecondaryContainer: p.ink,
    error: p.error,
    onError: p.page,
    surface: p.page,
    onSurface: p.ink,
    onSurfaceVariant: p.muted,
    surfaceContainerLowest: p.page,
    surfaceContainerLow: p.page,
    surfaceContainer: p.sidebar,
    surfaceContainerHigh: p.raised,
    surfaceContainerHighest: p.hover,
    surfaceTint: Colors.transparent,
    outline: p.muted,
    outlineVariant: p.line,
    inverseSurface: p.ink,
    onInverseSurface: p.page,
    inversePrimary: p.page,
  );

  // Sitka and Segoe UI Variable come with Windows 11, the fallbacks with 10.
  TextStyle serif(double size) => TextStyle(
    fontFamily: 'Sitka Heading',
    fontFamilyFallback: const ['Georgia'],
    fontSize: size,
    height: 1.25,
    letterSpacing: -0.2,
    color: p.ink,
  );
  TextStyle sans(double size, {FontWeight? weight, Color? color}) => TextStyle(
    fontFamily: 'Segoe UI Variable Text',
    fontFamilyFallback: const ['Segoe UI'],
    fontSize: size,
    height: 1.45,
    letterSpacing: 0,
    fontWeight: weight ?? FontWeight.w400,
    color: color ?? p.ink,
  );
  final button = sans(13, weight: FontWeight.w500);

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  );
  OutlineInputBorder fieldBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: color),
  );

  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Segoe UI Variable Text',
    fontFamilyFallback: const ['Segoe UI'],
    visualDensity: VisualDensity.compact,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: p.hover,
    focusColor: p.hover,
    dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
    textTheme: TextTheme(
      headlineMedium: serif(30),
      headlineSmall: serif(22),
      titleLarge: sans(18, weight: FontWeight.w500),
      titleMedium: sans(15, weight: FontWeight.w600),
      titleSmall: sans(13, weight: FontWeight.w600, color: p.muted),
      bodyLarge: sans(16),
      bodyMedium: sans(14),
      bodySmall: sans(13, color: p.muted),
      labelLarge: button,
      labelMedium: sans(12),
      labelSmall: sans(12, color: p.muted),
    ),
    iconTheme: IconThemeData(color: p.muted, size: 18),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: p.muted,
        shape: rounded,
        iconSize: 18,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: rounded, textStyle: button),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: rounded,
        textStyle: button,
        foregroundColor: p.ink,
        side: BorderSide(color: p.line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: rounded,
        textStyle: button,
        foregroundColor: p.muted,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: p.sidebar,
      hoverColor: p.hover,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      hintStyle: sans(14, color: p.muted),
      prefixStyle: sans(14, color: p.muted),
      errorStyle: sans(12, color: p.error),
      border: fieldBorder(p.line),
      enabledBorder: fieldBorder(p.line),
      focusedBorder: fieldBorder(p.muted),
      errorBorder: fieldBorder(p.error),
      focusedErrorBorder: fieldBorder(p.error),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.raised,
      titleTextStyle: serif(22),
      contentTextStyle: sans(14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.line),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.raised,
      textStyle: sans(14),
      labelTextStyle: WidgetStatePropertyAll(sans(14)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: p.line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 420,
      backgroundColor: p.ink,
      contentTextStyle: sans(13, color: p.page),
      actionTextColor: p.page,
      shape: rounded,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      textStyle: sans(12, color: p.page),
      decoration: BoxDecoration(
        color: p.ink,
        borderRadius: BorderRadius.circular(6),
      ),
    ),
  );
}
