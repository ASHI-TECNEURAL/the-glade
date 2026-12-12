import 'package:flutter/material.dart';

abstract final class GladeSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const touch = 44.0;
  static const cardRadius = 22.0;
  static const controlRadius = 24.0;
  static const phoneBreakpoint = 650.0;
  static const desktopBreakpoint = 1100.0;
  static const transition = Duration(milliseconds: 220);
}

@immutable
class GladeColors extends ThemeExtension<GladeColors> {
  const GladeColors({
    this.forest = const Color(0xFF10251E),
    this.panel = const Color(0xFF142A23),
    this.ivory = const Color(0xFFFFF7DF),
    this.sage = const Color(0xFFA9C4AA),
    this.gold = const Color(0xFFEFCD84),
    this.muted = const Color(0xFFC7D0BE),
  });
  final Color forest, panel, ivory, sage, gold, muted;
  Color get border => sage.withValues(alpha: .32);
  Color get userMessage =>
      Color.alphaBlend(gold.withValues(alpha: .14), forest);

  static GladeColors of(BuildContext context) =>
      Theme.of(context).extension<GladeColors>()!;

  @override
  GladeColors copyWith({
    Color? forest,
    Color? panel,
    Color? ivory,
    Color? sage,
    Color? gold,
    Color? muted,
  }) => GladeColors(
    forest: forest ?? this.forest,
    panel: panel ?? this.panel,
    ivory: ivory ?? this.ivory,
    sage: sage ?? this.sage,
    gold: gold ?? this.gold,
    muted: muted ?? this.muted,
  );

  @override
  GladeColors lerp(covariant GladeColors? other, double t) {
    if (other == null) return this;
    return GladeColors(
      forest: Color.lerp(forest, other.forest, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      ivory: Color.lerp(ivory, other.ivory, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}

ThemeData buildGladeTheme() {
  const c = GladeColors();
  return ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    fontFamily: 'GladeSans',
    scaffoldBackgroundColor: c.forest,
    extensions: const [c],
    colorScheme: ColorScheme.dark(
      primary: c.gold,
      onPrimary: c.forest,
      surface: c.panel,
      onSurface: c.ivory,
      secondary: c.sage,
    ),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontFamily: 'GladeSerif',
        fontSize: 40,
        height: 1.12,
        color: c.ivory,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'GladeSerif',
        fontSize: 30,
        height: 1.12,
        color: c.ivory,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: c.ivory,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: c.ivory),
      bodyMedium: TextStyle(fontSize: 13, height: 1.55, color: c.muted),
      labelMedium: TextStyle(fontSize: 11, height: 1.4, color: c.muted),
      labelSmall: TextStyle(fontSize: 10, height: 1.4, color: c.muted),
    ),
    iconTheme: IconThemeData(color: c.ivory, size: 20),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: c.forest,
        backgroundColor: c.gold,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? c.muted.withValues(alpha: .4)
              : c.ivory,
        ),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? c.gold.withValues(alpha: .25)
              : c.sage.withValues(alpha: .12),
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.panel,
      showDragHandle: true,
      modalBarrierColor: Colors.black54,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.panel,
      contentTextStyle: TextStyle(fontFamily: 'GladeSans', color: c.ivory),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: InputBorder.none,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(vertical: 12),
    ),
  );
}
