import 'package:material_ui/material_ui.dart';

@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.xs = 4,
    this.sm = 8,
    this.md = 16,
    this.lg = 24,
    this.xl = 32,
  });

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;

  @override
  AppSpacing copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
  }) {
    return AppSpacing(
      xs: xs ?? this.xs,
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
    );
  }

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;

    return AppSpacing(
      xs: _lerp(xs, other.xs, t),
      sm: _lerp(sm, other.sm, t),
      md: _lerp(md, other.md, t),
      lg: _lerp(lg, other.lg, t),
      xl: _lerp(xl, other.xl, t),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

abstract final class AppTheme {
  static const _primary = Color(0xFF0891B2);
  static const _darkInk = Color(0xFF0F2530);
  static const _lightTint = Color(0xFFE6F6FA);
  static const _accent = Color(0xFFE5484D);

  static ThemeData get light => _createTheme(Brightness.light);
  static ThemeData get dark => _createTheme(Brightness.dark);

  static ThemeData _createTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: _primary,
      brightness: brightness,
      surface: isDark ? _darkInk : Colors.white,
      error: _accent,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? _darkInk : const Color(0xFFF7FAFB),
      extensions: const [AppSpacing()],
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? _darkInk : const Color(0xFFF7FAFB),
        foregroundColor: isDark ? Colors.white : _darkInk,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF183641) : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? const Color(0xFF31515C) : const Color(0xFFDCE5E9),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? const Color(0xFF183641) : Colors.white,
        selectedColor: isDark ? _primary : _lightTint,
        side: BorderSide(
          color: isDark ? const Color(0xFF42616A) : const Color(0xFFDCE5E9),
        ),
        shape: const StadiumBorder(),
      ),
    );
  }
}
