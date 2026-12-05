import 'package:material_ui/material_ui.dart';

/// Colores del sistema de diseño (docs/ux-ui/design-system.md).
abstract final class AppColors {
  // Base «cal».
  static const cal = Color(0xFFF6F1E7);
  static const calSombra = Color(0xFFECE4D6);
  static const linea = Color(0xFFD6CBB8);
  static const tinta = Color(0xFF1F1B17);
  static const tintaSuave = Color(0xFF5A524A);
  static const almagre = Color(0xFFA8432F);

  // Tinte «Misterio» del modo recorrido.
  static const noche = Color(0xFF141113);
  static const nocheAlta = Color(0xFF221C1E);
  static const nocheBorde = Color(0xFF4A3F42);
  static const nocheTenue = Color(0xFF3A3134);
  static const granate = Color(0xFF5E1A24);
  static const oro = Color(0xFFA88B4A);
  static const oroBorde = Color(0xFF6B5A35);
  static const pergamino = Color(0xFFE8DFCF);
  static const pergaminoTenue = Color(0xFF9C8E7C);
  static const pergaminoApagado = Color(0xFF8F8273);
}

abstract final class AppFonts {
  static const display = 'Fraunces';
  static const text = 'Atkinson';
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.almagre,
    primary: AppColors.almagre,
    onPrimary: Colors.white,
    surface: AppColors.cal,
    onSurface: AppColors.tinta,
    onSurfaceVariant: AppColors.tintaSuave,
    outline: AppColors.linea,
    outlineVariant: AppColors.linea,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFF9F5EE),
    surfaceContainer: AppColors.calSombra,
    surfaceContainerHigh: AppColors.calSombra,
    surfaceContainerHighest: const Color(0xFFE4DACA),
    secondaryContainer: const Color(0xFFF0D9CF),
    onSecondaryContainer: AppColors.tinta,
  );
  return _base(scheme);
}

ThemeData buildTourTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.pergamino,
    onPrimary: AppColors.noche,
    secondary: AppColors.oro,
    onSecondary: AppColors.noche,
    surface: AppColors.noche,
    onSurface: AppColors.pergamino,
    onSurfaceVariant: AppColors.pergaminoTenue,
    outline: AppColors.nocheBorde,
    outlineVariant: AppColors.nocheTenue,
    surfaceContainerLow: AppColors.nocheAlta,
    surfaceContainer: AppColors.nocheAlta,
    surfaceContainerHigh: Color(0xFF2A2326),
    surfaceContainerHighest: Color(0xFF332A2D),
    error: Color(0xFFE5A49A),
  );
  return _base(scheme);
}

ThemeData _base(ColorScheme scheme) {
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: AppFonts.text,
    scaffoldBackgroundColor: scheme.surface,
  );
  final t = base.textTheme;
  TextStyle display(TextStyle? s, double size, {double height = 1.15}) =>
      (s ?? const TextStyle()).copyWith(
        fontFamily: AppFonts.display,
        fontWeight: FontWeight.w600,
        fontSize: size,
        height: height,
        letterSpacing: 0,
        color: scheme.onSurface,
      );
  return base.copyWith(
    textTheme: t.copyWith(
      displaySmall: display(t.displaySmall, 34, height: 1.08),
      headlineMedium: display(t.headlineMedium, 30, height: 1.1),
      headlineSmall: display(t.headlineSmall, 24),
      titleLarge: display(t.titleLarge, 20),
      titleMedium: t.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 16,
        color: scheme.onSurface,
      ),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 17, height: 1.45),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.4),
      labelLarge: t.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: display(t.titleLarge, 20),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppFonts.text,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
        foregroundColor: scheme.onSurface,
        textStyle: const TextStyle(
          fontFamily: AppFonts.text,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.secondaryContainer,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppFonts.text,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
          color: scheme.onSurface,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}

/// Duración en formato «3:00».
String formatClock(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// Duración aproximada en minutos, para textos («10 min»).
String formatMinutes(Duration d) {
  final m = (d.inSeconds / 60).round();
  return '$m min';
}
