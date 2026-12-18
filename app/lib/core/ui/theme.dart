import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Colores del sistema de diseño v2, «pop editorial» (docs/ux-ui/design-system.md).
abstract final class AppColors {
  // Base clara: rosa pastel, tinta negra y papel blanco.
  static const rosa = Color(0xFFFBE1EE);
  static const rosaSombra = Color(0xFFF1CDDF);
  static const papel = Color(0xFFFFFFFF);
  static const linea = Color(0xFF111111);
  static const tinta = Color(0xFF111111);
  static const tintaSuave = Color(0xFF4D3F49);
  static const rojo = Color(0xFFD13A40);

  /// Relleno de los botones principales y de lo elegido en el modo claro.
  static const boton = Color(0xFFD3C7FF);

  // Base oscura: ciruela casi negra, papel ciruela y tinta clara rosada. El
  // rosa pasa a ser el color de los botones y de lo elegido.
  static const ciruela = Color(0xFF1A1218);
  static const ciruelaPapel = Color(0xFF2A1F28);
  static const ciruelaSombra = Color(0xFF433340);
  static const tintaClara = Color(0xFFF8EEF4);
  static const tintaClaraSuave = Color(0xFFD2BFCB);
  static const rojoClaro = Color(0xFFFF8F87);

  /// El rosa de los botones y de lo elegido en el modo oscuro: más vivo que
  /// el del fondo claro, para que se vea sobre el ciruela.
  static const rosaVivo = Color(0xFFF6C6E7);

  // Tintes de las temáticas.
  static const lila = Color(0xFFB9A6FF);
  static const amarillo = Color(0xFFFFDA47);
  static const coral = Color(0xFFFF7D5E);
  static const lima = Color(0xFFCFF25B);
  static const celeste = Color(0xFF8FD6FF);
  static const menta = Color(0xFF8FE3B8);

  // Modo recorrido: negro con retícula de puntos y acento lila.
  static const noche = Color(0xFF0E0E0E);
  static const nocheAlta = Color(0xFF1B1B1B);
  static const nocheBorde = Color(0xFF3A3A3A);
  static const nocheTenue = Color(0xFF2A2A2A);
  static const punto = Color(0xFF2C2C2C);
  static const acento = lila;
  static const acentoBorde = Color(0xFF6E5FB3);
  static const acentoFondo = Color(0xFF2B2440);
  static const claro = Color(0xFFF7F3EE);
  static const claroTenue = Color(0xFFA9A4A0);
  static const claroApagado = Color(0xFF8A8580);

  /// El tinte de una temática, más claro, para rellenar algo grande en el
  /// modo claro sin que pese sobre el rosa pastel.
  static Color soft(String name) => Color.lerp(tint(name), papel, 0.42)!;

  /// Tinte de una temática por el nombre de color del catálogo.
  static Color tint(String name) => switch (name) {
    'lila' => lila,
    'amarillo' => amarillo,
    'coral' => coral,
    'lima' => lima,
    'celeste' => celeste,
    'menta' => menta,
    _ => papel,
  };
}

abstract final class AppFonts {
  /// Grotesca extracondensada para titulares en mayúsculas.
  static const display = 'ArchivoCondensada';

  /// Grotesca de texto y de titulares en minúsculas.
  static const text = 'Archivo';

  /// Monoespaciada para etiquetas y datos.
  static const mono = 'SpaceMono';
}

/// Etiqueta monoespaciada en mayúsculas («4 PARADAS · A PIE»).
TextStyle monoLabel({double size = 12, Color? color, FontWeight weight = FontWeight.w400}) =>
    TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: size,
      letterSpacing: 0.4,
      fontWeight: weight,
      height: 1.3,
      color: color,
    );

/// Titular extracondensado en mayúsculas. Sin [color], el del texto de
/// alrededor (la tinta del tema).
TextStyle posterStyle(double size, {Color? color}) => TextStyle(
  fontFamily: AppFonts.display,
  fontWeight: FontWeight.w900,
  fontSize: size,
  height: 0.92,
  letterSpacing: 0,
  color: color,
);

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.lila,
    primary: AppColors.tinta,
    onPrimary: AppColors.papel,
    // Lo elegido y los botones principales: lila con borde y texto en tinta,
    // nunca negro sobre el rosa.
    primaryContainer: AppColors.boton,
    onPrimaryContainer: AppColors.tinta,
    secondary: AppColors.boton,
    onSecondary: AppColors.tinta,
    surface: AppColors.rosa,
    onSurface: AppColors.tinta,
    onSurfaceVariant: AppColors.tintaSuave,
    outline: AppColors.linea,
    outlineVariant: AppColors.rosaSombra,
    surfaceContainerLowest: AppColors.papel,
    surfaceContainerLow: AppColors.papel,
    surfaceContainer: AppColors.papel,
    surfaceContainerHigh: AppColors.papel,
    surfaceContainerHighest: AppColors.rosaSombra,
    secondaryContainer: AppColors.boton,
    onSecondaryContainer: AppColors.tinta,
    error: AppColors.rojo,
  );
  return _base(scheme);
}

/// Modo oscuro: la misma composición sobre ciruela, con tinta clara y el
/// rosa como acento. Las pegatinas, los sellos y los dibujos de las
/// temáticas no cambian: son objetos de color sobre el fondo.
ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.lila,
    brightness: Brightness.dark,
    primary: AppColors.rosaVivo,
    onPrimary: AppColors.tinta,
    primaryContainer: AppColors.rosaVivo,
    onPrimaryContainer: AppColors.tinta,
    secondary: AppColors.lila,
    onSecondary: AppColors.tinta,
    surface: AppColors.ciruela,
    onSurface: AppColors.tintaClara,
    onSurfaceVariant: AppColors.tintaClaraSuave,
    outline: AppColors.tintaClara,
    outlineVariant: AppColors.ciruelaSombra,
    surfaceContainerLowest: AppColors.ciruelaPapel,
    surfaceContainerLow: AppColors.ciruelaPapel,
    surfaceContainer: AppColors.ciruelaPapel,
    surfaceContainerHigh: AppColors.ciruelaPapel,
    surfaceContainerHighest: AppColors.ciruelaSombra,
    secondaryContainer: AppColors.lila,
    onSecondaryContainer: AppColors.tinta,
    inverseSurface: AppColors.tintaClara,
    onInverseSurface: AppColors.tinta,
    error: AppColors.rojoClaro,
  );
  return _base(scheme);
}

/// Iconos de la barra de estado del móvil legibles sobre el fondo: oscuros
/// sobre el rosa, claros sobre el ciruela y el negro del recorrido.
SystemUiOverlayStyle statusBarFor(Brightness background) => SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: background == Brightness.dark ? Brightness.light : Brightness.dark,
  statusBarBrightness: background,
  systemNavigationBarIconBrightness: background == Brightness.dark
      ? Brightness.light
      : Brightness.dark,
);

/// Colores de la base, clara u oscura, para lo que se pinta a mano.
extension PopColors on BuildContext {
  /// Papel de las tarjetas: blanco o ciruela.
  Color get card => Theme.of(this).colorScheme.surfaceContainer;

  /// Tinta de textos, iconos y bordes.
  Color get ink => Theme.of(this).colorScheme.onSurface;

  /// Tinta de los textos secundarios.
  Color get inkSoft => Theme.of(this).colorScheme.onSurfaceVariant;

  /// Fondo de lo elegido y de los botones principales (lila en claro, rosa
  /// en oscuro) y su texto, en tinta en los dos.
  Color get chosen => Theme.of(this).colorScheme.primaryContainer;
  Color get onChosen => Theme.of(this).colorScheme.onPrimaryContainer;

  /// Borde de lo elegido: tinta en claro, porque el lila se distingue poco
  /// del blanco y del rosa; en oscuro, el mismo rosa.
  Color get chosenEdge => chosenEdgeOf(Theme.of(this).colorScheme);
}

/// Borde de lo elegido para un esquema de color (ver [PopColors.chosenEdge]).
Color chosenEdgeOf(ColorScheme scheme) =>
    scheme.brightness == Brightness.light ? scheme.onSurface : scheme.primaryContainer;

ThemeData buildTourTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.claro,
    onPrimary: AppColors.noche,
    secondary: AppColors.acento,
    onSecondary: AppColors.noche,
    surface: AppColors.noche,
    onSurface: AppColors.claro,
    onSurfaceVariant: AppColors.claroTenue,
    outline: AppColors.nocheBorde,
    outlineVariant: AppColors.nocheTenue,
    surfaceContainerLow: AppColors.nocheAlta,
    surfaceContainer: AppColors.nocheAlta,
    surfaceContainerHigh: Color(0xFF232323),
    surfaceContainerHighest: Color(0xFF2C2C2C),
    error: Color(0xFFFF9A8A),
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
  TextStyle grotesk(
    TextStyle? s,
    double size,
    FontWeight w, {
    double spacing = 0,
    double height = 1.1,
  }) => (s ?? const TextStyle()).copyWith(
    fontFamily: AppFonts.text,
    fontWeight: w,
    fontSize: size,
    height: height,
    letterSpacing: spacing,
    color: scheme.onSurface,
  );
  TextStyle poster(TextStyle? s, double size) =>
      (s ?? const TextStyle()).merge(posterStyle(size, color: scheme.onSurface));
  return base.copyWith(
    textTheme: t.copyWith(
      displayLarge: poster(t.displayLarge, 72),
      displayMedium: grotesk(t.displayMedium, 44, FontWeight.w600, spacing: -1.6, height: 1.0),
      displaySmall: poster(t.displaySmall, 40),
      headlineMedium: poster(t.headlineMedium, 34),
      headlineSmall: grotesk(t.headlineSmall, 24, FontWeight.w800, spacing: -0.6),
      titleLarge: grotesk(t.titleLarge, 20, FontWeight.w800, spacing: -0.4),
      titleMedium: grotesk(t.titleMedium, 16, FontWeight.w600, spacing: -0.1, height: 1.25),
      bodyLarge: t.bodyLarge?.copyWith(fontSize: 17, height: 1.45),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.4),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      labelSmall: monoLabel(color: scheme.onSurfaceVariant),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: grotesk(t.titleLarge, 20, FontWeight.w800, spacing: -0.4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        minimumSize: const Size(64, 56),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppFonts.text,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ).copyWith(side: _chosenSide(scheme)),
    ),
    // Interruptores sin negro en claro: encendido, lila con bolita de tinta.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? scheme.onPrimaryContainer : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? scheme.primaryContainer : null,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? chosenEdgeOf(scheme) : null,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline, width: 1.5),
        foregroundColor: scheme.onSurface,
        textStyle: const TextStyle(
          fontFamily: AppFonts.text,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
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
    listTileTheme: ListTileThemeData(
      titleTextStyle: grotesk(t.titleMedium, 16, FontWeight.w600),
      subtitleTextStyle: TextStyle(
        fontFamily: AppFonts.text,
        fontSize: 14,
        color: scheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Borde de los botones principales: en claro, tinta (o tinta tenue si el
/// botón está desactivado); en oscuro y en el recorrido, ninguno.
WidgetStateProperty<BorderSide?>? _chosenSide(ColorScheme scheme) =>
    scheme.brightness == Brightness.light
    ? WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled)
              ? scheme.onSurface.withValues(alpha: 0.25)
              : chosenEdgeOf(scheme),
          width: 1.5,
        ),
      )
    : null;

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
