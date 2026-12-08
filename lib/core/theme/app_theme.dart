import 'package:flutter/material.dart';

import 'tokens.dart';

/// Brand colours that do not fit in [ColorScheme] (price moves, flashes).
@immutable
class TradeColors extends ThemeExtension<TradeColors> {
  const TradeColors({
    required this.up,
    required this.down,
    required this.upFlash,
    required this.downFlash,
    required this.goldTint,
    required this.hairline,
    required this.textSecondary,
  });

  final Color up;
  final Color down;
  final Color upFlash;
  final Color downFlash;
  final Color goldTint;
  final Color hairline;
  final Color textSecondary;

  static const light = TradeColors(
    up: AppPalette.up,
    down: AppPalette.down,
    upFlash: Color(0x331E9E5A),
    downFlash: Color(0x33D64545),
    goldTint: AppPalette.goldTint,
    hairline: AppPalette.hairline,
    textSecondary: AppPalette.inkSecondary,
  );

  /// Colour for a signed amount: green above zero, red below, neutral at zero.
  Color forSign(int sign) => sign > 0
      ? up
      : sign < 0
      ? down
      : textSecondary;

  @override
  TradeColors copyWith({
    Color? up,
    Color? down,
    Color? upFlash,
    Color? downFlash,
    Color? goldTint,
    Color? hairline,
    Color? textSecondary,
  }) => TradeColors(
    up: up ?? this.up,
    down: down ?? this.down,
    upFlash: upFlash ?? this.upFlash,
    downFlash: downFlash ?? this.downFlash,
    goldTint: goldTint ?? this.goldTint,
    hairline: hairline ?? this.hairline,
    textSecondary: textSecondary ?? this.textSecondary,
  );

  @override
  TradeColors lerp(TradeColors? other, double t) {
    if (other == null) return this;
    return TradeColors(
      up: Color.lerp(up, other.up, t)!,
      down: Color.lerp(down, other.down, t)!,
      upFlash: Color.lerp(upFlash, other.upFlash, t)!,
      downFlash: Color.lerp(downFlash, other.downFlash, t)!,
      goldTint: Color.lerp(goldTint, other.goldTint, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
    );
  }
}

extension TradeThemeContext on BuildContext {
  TradeColors get tradeColors => Theme.of(this).extension<TradeColors>()!;
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
}

abstract final class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppPalette.gold,
      // Near-black on gold reads far better than white on gold.
      onPrimary: AppPalette.ink,
      primaryContainer: AppPalette.goldTint,
      onPrimaryContainer: AppPalette.ink,
      secondary: AppPalette.deepGold,
      onSecondary: AppPalette.white,
      secondaryContainer: AppPalette.goldTint,
      onSecondaryContainer: AppPalette.ink,
      surface: AppPalette.white,
      onSurface: AppPalette.ink,
      onSurfaceVariant: AppPalette.inkSecondary,
      surfaceContainerLowest: AppPalette.white,
      surfaceContainerLow: AppPalette.offWhite,
      surfaceContainer: AppPalette.offWhite,
      surfaceContainerHigh: AppPalette.offWhite,
      surfaceContainerHighest: AppPalette.offWhite,
      outline: AppPalette.hairline,
      outlineVariant: AppPalette.hairline,
      error: AppPalette.error,
      onError: AppPalette.white,
      surfaceTint: Colors.transparent,
      shadow: Colors.transparent,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: Brightness.light,
    );
    final text = _tabular(
      base.textTheme.apply(
        bodyColor: AppPalette.ink,
        displayColor: AppPalette.ink,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppPalette.white,
      textTheme: text,
      dividerColor: AppPalette.hairline,
      splashFactory: InkSparkle.splashFactory,
      extensions: const [TradeColors.light],
      appBarTheme: AppBarTheme(
        backgroundColor: AppPalette.white,
        foregroundColor: AppPalette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        shape: const Border(bottom: BorderSide(color: AppPalette.hairline)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppPalette.white,
        indicatorColor: AppPalette.goldTint,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppPalette.deepGold
                : AppPalette.inkSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppPalette.deepGold
                : AppPalette.inkSecondary,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.hairline,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.offWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: const BorderSide(color: AppPalette.hairline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: AppPalette.gold,
              foregroundColor: AppPalette.ink,
              disabledBackgroundColor: AppPalette.hairline,
              disabledForegroundColor: AppPalette.inkSecondary,
              minimumSize: const Size.fromHeight(52),
              textStyle: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
            ).copyWith(
              overlayColor: const WidgetStatePropertyAll(Color(0x33A67C00)),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.deepGold,
          side: const BorderSide(color: AppPalette.gold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppPalette.deepGold),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppPalette.goldTint,
          selectedForegroundColor: AppPalette.ink,
          foregroundColor: AppPalette.inkSecondary,
          side: const BorderSide(color: AppPalette.hairline),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppPalette.white,
        selectedColor: AppPalette.goldTint,
        side: const BorderSide(color: AppPalette.hairline),
        labelStyle: text.labelLarge,
        showCheckmark: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.offWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppPalette.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppPalette.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppPalette.gold, width: 1.5),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppPalette.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppPalette.white,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppPalette.white,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppPalette.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppPalette.white),
        actionTextColor: AppPalette.gold,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppPalette.gold,
        foregroundColor: AppPalette.ink,
        elevation: 0,
        highlightElevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppPalette.gold,
      ),
    );
  }

  /// Applies tabular figures to every text style, so digits have a fixed
  /// width and live prices never jitter horizontally.
  static TextTheme _tabular(TextTheme t) {
    const features = [FontFeature.tabularFigures()];
    TextStyle? f(TextStyle? s) => s?.copyWith(fontFeatures: features);
    return t.copyWith(
      displayLarge: f(t.displayLarge),
      displayMedium: f(t.displayMedium),
      displaySmall: f(t.displaySmall),
      headlineLarge: f(t.headlineLarge),
      headlineMedium: f(t.headlineMedium),
      headlineSmall: f(t.headlineSmall),
      titleLarge: f(t.titleLarge),
      titleMedium: f(t.titleMedium),
      titleSmall: f(t.titleSmall),
      bodyLarge: f(t.bodyLarge),
      bodyMedium: f(t.bodyMedium),
      bodySmall: f(t.bodySmall),
      labelLarge: f(t.labelLarge),
      labelMedium: f(t.labelMedium),
      labelSmall: f(t.labelSmall),
    );
  }
}
