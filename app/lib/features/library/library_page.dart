import 'package:material_ui/material_ui.dart';

import '../../app.dart' show appName;
import '../../core/app_state.dart';
import '../../core/ui/pop.dart';
import '../route_detail/route_detail_page.dart';

/// Rutas guardadas en el móvil.
class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final route = state.route!;
    final scheme = Theme.of(context).colorScheme;
    final heard = route.stops.where((s) => state.stamps.containsKey(s.id)).length;
    final marked = route.stops.where((s) => state.points.containsKey(s.id)).length;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('mis rutas', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            color: scheme.surfaceContainer,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RouteDetailPage()),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.playableEntry case final entry?)
                    SizedBox(
                      height: 120,
                      child: ClipRect(
                        child: TopicArt(topic: entry.topic, kind: BlobKind.squircle, seed: 2, clip: false),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(route.title, style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.offline_pin, size: 16, color: scheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              'En el móvil · funciona sin conexión',
                              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: heard / route.stops.length,
                          borderRadius: BorderRadius.circular(4),
                          minHeight: 6,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$heard de ${route.stops.length} paradas escuchadas · '
                          '$marked ${marked == 1 ? 'punto marcado' : 'puntos marcados'}',
                          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (marked > 0)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_off_outlined),
              title: const Text('Borrar puntos marcados'),
              subtitle: const Text(
                'Las paradas volverán a empezar con «Ya estoy aquí» hasta que '
                'las marques de nuevo.',
              ),
              onTap: () => _confirmClear(context, state),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: const Text('Acerca de esta versión'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: appName,
              applicationVersion: 'Versión de prueba 0.3.1',
              applicationLegalese:
                  'Guiones en borrador. ${_voice(state)} Sin cuentas, sin '
                  'anuncios y sin enviar datos.',
            ),
          ),
        ],
      ),
    );
  }

  static String _voice(AppState state) {
    final r = state.recordings;
    if (r.isEmpty) return 'Voz provisional: la síntesis del propio móvil.';
    final credit = r.credit ?? 'Voz grabada';
    return r.complete
        ? '$credit. Grabación provisional.'
        : '$credit. Grabación provisional; lo que no está grabado se lee con la '
              'voz del móvil.';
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
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok == true) await state.clearPoints();
  }
}
