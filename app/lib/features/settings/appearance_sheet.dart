import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';

/// Nombre de cada apariencia, como se ve en la app.
String themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'Según el móvil',
  ThemeMode.light => 'Siempre claro',
  ThemeMode.dark => 'Siempre oscuro',
};

/// Elegir claro, oscuro o lo que diga el móvil. Se aplica al momento y se
/// guarda en el móvil.
Future<void> showAppearance(BuildContext context) {
  final state = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => ValueListenableBuilder(
      valueListenable: state.themeMode,
      builder: (sheet, mode, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('apariencia', style: Theme.of(sheet).textTheme.displayMedium),
              const SizedBox(height: 8),
              RadioGroup<ThemeMode>(
                groupValue: mode,
                onChanged: (m) {
                  if (m != null) state.setThemeMode(m);
                },
                child: Column(
                  children: [
                    for (final (m, detail) in const [
                      (ThemeMode.system, 'Claro u oscuro, como lo tengas en los ajustes del móvil'),
                      (ThemeMode.light, 'Rosa y tinta negra'),
                      (ThemeMode.dark, 'Ciruela y tinta clara, para la noche'),
                    ])
                      RadioListTile(
                        contentPadding: EdgeInsets.zero,
                        value: m,
                        title: Text(themeModeLabel(m)),
                        subtitle: Text(detail),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Durante el recorrido la pantalla es siempre negra, en los dos modos: '
                'así se nota que has entrado en la historia.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Theme.of(sheet).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
