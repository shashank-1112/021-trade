import 'package:flutter/widgets.dart';

/// Raw design tokens. Widgets never use these directly: they read colours from
/// the [ThemeData] / `TradeColors` extension built in `app_theme.dart`.
abstract final class AppPalette {
  static const white = Color(0xFFFFFFFF);
  static const offWhite = Color(0xFFFAF7F0);
  static const gold = Color(0xFFC9A227);
  static const deepGold = Color(0xFFA67C00);
  static const goldTint = Color(0xFFF6EBC8);
  static const ink = Color(0xFF1A1A1A);
  static const inkSecondary = Color(0xFF6B6B6B);
  static const hairline = Color(0xFFEDE6D3);

  /// Light end of the logo's gold gradient (fades to [deepGold]).
  static const logoGoldLight = Color(0xFFD3A92B);

  /// Price-move colours. Reserved for price direction only.
  static const up = Color(0xFF1E9E5A);
  static const down = Color(0xFFD64545);

  /// Form/validation errors. Deliberately distinct from [down] so an error
  /// never reads as a price move.
  static const error = Color(0xFFB3261E);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadii {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
}

abstract final class AppDurations {
  /// Length of the green/red flash behind a price that just changed.
  static const flash = Duration(milliseconds: 300);
}
