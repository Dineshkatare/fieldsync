import 'package:material_ui/material_ui.dart';

/// Light and dark Material 3 themes generated from one seed colour, so both
/// modes stay consistent when the brand colour changes.
abstract final class AppTheme {
  static const _seed = Color(0xFF00696B);

  static final ThemeData light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
  );

  static final ThemeData dark = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
  );
}
