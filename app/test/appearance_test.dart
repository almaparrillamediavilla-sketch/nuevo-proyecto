import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/theme.dart';

void main() {
  test('la apariencia se guarda y se lee', () async {
    final storage = MemoryStorage();
    final state = AppState(storage: storage);
    await state.loadThemeMode();
    expect(state.themeMode.value, ThemeMode.system, reason: 'por defecto, según el móvil');

    await state.setThemeMode(ThemeMode.dark);
    expect(storage.theme, 'dark');
    final again = AppState(storage: storage);
    await again.loadThemeMode();
    expect(again.themeMode.value, ThemeMode.dark);

    storage.theme = 'algo-raro';
    await again.loadThemeMode();
    expect(again.themeMode.value, ThemeMode.system);
  });

  testWidgets('la app cambia de tema al momento', (tester) async {
    // Sin contenido cargado, la app muestra la rueda de carga (que no para,
    // así que se avanza el reloj a mano: el cambio de tema dura 200 ms).
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final state = AppState(storage: MemoryStorage());
    await tester.pumpWidget(RutaApp(state: state));
    Brightness brightness() => Theme.of(tester.element(find.byType(AppShell))).brightness;

    await tester.pump(const Duration(seconds: 1));
    expect(brightness(), Brightness.dark, reason: 'sigue al móvil');

    await state.setThemeMode(ThemeMode.light);
    await tester.pump(); // empieza la transición
    await tester.pump(const Duration(seconds: 1));
    expect(brightness(), Brightness.light);

    await state.setThemeMode(ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(brightness(), Brightness.dark);
    expect(Theme.of(tester.element(find.byType(AppShell))).colorScheme.surface, AppColors.ciruela);
  });

  double ratio(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  test('en claro, lo elegido y los botones no son negros y se leen (WCAG)', () {
    final light = buildLightTheme().colorScheme;
    expect(light.primaryContainer, AppColors.boton);
    expect(light.primaryContainer, isNot(AppColors.tinta));
    expect(ratio(light.onPrimaryContainer, light.primaryContainer), greaterThan(7));
    // El borde de tinta separa el lila del blanco y del rosa (3:1 como mínimo).
    final edge = chosenEdgeOf(light);
    expect(ratio(edge, light.surfaceContainer), greaterThan(3));
    expect(ratio(edge, light.surface), greaterThan(3));
    final button = buildLightTheme().filledButtonTheme.style!;
    expect(button.backgroundColor!.resolve({}), AppColors.boton);
    expect(button.side!.resolve({})!.color, AppColors.tinta);
  });

  test('contraste del modo oscuro (WCAG)', () {
    final dark = buildDarkTheme().colorScheme;

    expect(ratio(dark.onSurface, dark.surface), greaterThan(7));
    expect(ratio(dark.onSurfaceVariant, dark.surface), greaterThan(7));
    expect(ratio(dark.onSurface, dark.surfaceContainer), greaterThan(7));
    expect(ratio(dark.onSurfaceVariant, dark.surfaceContainer), greaterThan(4.5));
    expect(ratio(dark.onPrimary, dark.primary), greaterThan(7));
    expect(ratio(dark.onPrimaryContainer, dark.primaryContainer), greaterThan(7));
    expect(buildDarkTheme().filledButtonTheme.style!.side, isNull);
  });
}
