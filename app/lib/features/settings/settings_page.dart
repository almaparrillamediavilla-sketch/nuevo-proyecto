import 'package:material_ui/material_ui.dart';

import '../../app.dart' show appName, appVersion;
import '../../core/app_state.dart';
import '../../core/ui/theme.dart';
import '../welcome/welcome_page.dart';
import 'appearance_sheet.dart';

/// La rueda de los ajustes, en la esquina de arriba de cada pestaña: redonda
/// y con borde para que se vea.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Ajustes',
      child: Semantics(
        button: true,
        label: 'Ajustes',
        excludeSemantics: true,
        child: Material(
          color: context.card,
          shape: CircleBorder(side: BorderSide(color: context.ink, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
            child: SizedBox.square(
              dimension: 48,
              child: Icon(Icons.settings_outlined, color: context.ink, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ajustes: apariencia, paradas que empiezan solas, volver a ver la
/// intro, créditos, versión y borrar los puntos marcados. Se abre con la rueda
/// de arriba de cada pestaña.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final marked = state.playableRoutes
        .expand((r) => r.content.stops)
        .where((s) => state.points.containsKey(s.id))
        .length;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text('ajustes', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 6),
          Text(
            'Todo se guarda en este móvil: sin cuentas y sin enviar datos.',
            style: TextStyle(color: context.inkSoft),
          ),
          const SizedBox(height: 20),
          ValueListenableBuilder(
            valueListenable: state.themeMode,
            builder: (context, mode, _) => _SettingRow(
              icon: Icons.contrast,
              title: 'Apariencia',
              subtitle: themeModeLabel(mode),
              onTap: () => showAppearance(context),
            ),
          ),
          ListenableBuilder(
            listenable: state,
            builder: (context, _) => _SettingRow(
              icon: Icons.near_me_outlined,
              title: 'Empezar cada parada al llegar',
              subtitle: state.autoStart
                  ? 'Con la ubicación, la parada empieza sola: el móvil vibra y suena.'
                  : 'El móvil vibra al llegar y te pregunta si empiezas.',
              onTap: () => state.setAutoStart(!state.autoStart),
              trailing: ExcludeSemantics(
                child: Switch(value: state.autoStart, onChanged: state.setAutoStart),
              ),
              toggled: state.autoStart,
            ),
          ),
          _SettingRow(
            icon: Icons.headphones_outlined,
            title: 'Ver la intro',
            subtitle: 'Qué es $appName, en un minuto con voz y sonido',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (page) => WelcomePage(onDone: () => Navigator.of(page).pop()),
              ),
            ),
          ),
          _SettingRow(
            icon: Icons.photo_library_outlined,
            title: 'Créditos de las fotos',
            subtitle: 'Autoría y licencia de cada foto',
            onTap: () => showPhotoCredits(context),
          ),
          if (state.places.maps.isNotEmpty)
            _SettingRow(
              icon: Icons.map_outlined,
              title: 'Créditos de los mapas',
              subtitle: 'De dónde salen las calles, el río y los edificios',
              onTap: () => showMapCredits(context),
            ),
          _SettingRow(
            icon: Icons.info_outline,
            title: 'Acerca de esta versión',
            subtitle: 'Versión de prueba $appVersion',
            onTap: () => showLicensePage(
              context: context,
              applicationName: appName,
              applicationVersion: 'Versión de prueba $appVersion',
              applicationLegalese:
                  'Guiones en borrador. ${_voice(state)} Sin cuentas, sin '
                  'anuncios y sin enviar datos.',
            ),
          ),
          _SettingRow(
            icon: Icons.location_off_outlined,
            title: 'Borrar puntos marcados',
            subtitle: marked == 0
                ? 'No hay ningún punto marcado.'
                : '${marked == 1 ? '1 punto' : '$marked puntos'}. Las paradas volverán a '
                      'usar su punto aproximado hasta que las marques de nuevo.',
            onTap: marked == 0 ? null : () => _confirmClear(context, state),
          ),
        ],
      ),
    );
  }

  static String _voice(AppState state) {
    final recorded = [
      for (final r in state.playableRoutes)
        if (!r.recordings.isEmpty) r.recordings,
    ];
    if (recorded.isEmpty) return 'Voz provisional: la síntesis del propio móvil.';
    final credit = recorded.first.credit ?? 'Voz grabada';
    return '$credit. Grabación provisional; lo que no está grabado se lee con '
        'la voz del móvil.';
  }

  Future<void> _confirmClear(BuildContext context, AppState state) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar los puntos marcados?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Borrar')),
        ],
      ),
    );
    if (ok == true) await state.clearPoints();
  }
}

/// Fila de ajuste en tarjeta, con icono en círculo y flecha.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.toggled,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// En lugar de la flecha (un interruptor, por ejemplo).
  final Widget? trailing;

  /// Si la fila es un interruptor, su estado, para el lector de pantalla.
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final ink = onTap == null ? context.inkSoft : context.ink;
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.card,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: ink, width: 1.5),
                    ),
                    child: Icon(icon, color: ink),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: ink),
                        ),
                        const SizedBox(height: 2),
                        Text(subtitle, style: TextStyle(fontSize: 14, color: context.inkSoft)),
                      ],
                    ),
                  ),
                  if (trailing != null)
                    trailing!
                  else if (onTap != null)
                    Icon(Icons.chevron_right, color: ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return toggled == null
        ? row
        : MergeSemantics(
            child: Semantics(toggled: toggled, child: row),
          );
  }
}

/// Autoría y licencia de todas las fotos de la app.
void showPhotoCredits(BuildContext context) {
  final photos = AppScope.of(context).photos.byId.values.toList();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          Text('fotos', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 8),
          const Text(
            'Fotos de Wikimedia Commons con licencia libre. Se pueden usar '
            'citando a quien las hizo y su licencia.',
          ),
          const SizedBox(height: 16),
          for (final p in photos)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${p.author} · ${p.license}'),
                  Text(p.source, style: monoLabel(size: 12)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// De dónde salen los datos de los mapas y su licencia (la ODbL pide citar
/// a OpenStreetMap donde se usan).
void showMapCredits(BuildContext context) {
  final credits = {for (final m in AppScope.of(context).places.maps) m.attribution};
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('mapas', style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 8),
            const Text(
              'Las calles, el río, los parques y los edificios salen de datos '
              'abiertos, sin claves ni pagos. El camino a pie entre paradas se '
              'calcula en el propio móvil con esas calles.',
            ),
            const SizedBox(height: 16),
            for (final c in credits)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(c, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            Text(
              'OpenStreetMap: opendatacommons.org/licenses/odbl · '
              'Overture Maps: overturemaps.org',
              style: monoLabel(size: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
