import 'package:material_ui/material_ui.dart';

import '../../app.dart' show appName;
import '../../core/app_state.dart';
import '../../core/routing/custom_route.dart';
import '../../core/ui/cover.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/theme.dart';
import '../create/create_route_page.dart';
import '../route_detail/route_detail_page.dart';
import 'appearance_sheet.dart';

/// Rutas guardadas en el móvil.
class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final routes = state.playableRoutes;
    final scheme = Theme.of(context).colorScheme;
    final marked = routes
        .expand((r) => r.content.stops)
        .where((s) => state.points.containsKey(s.id))
        .length;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Row(
            children: [
              Expanded(child: Text('mis rutas', style: Theme.of(context).textTheme.displayMedium)),
              IconButton(
                tooltip: 'Apariencia',
                onPressed: () => showAppearance(context),
                icon: const Icon(Icons.contrast),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Van dentro de la app y funcionan sin conexión.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          if (state.customRoutes.isNotEmpty) ...[
            Text('Creadas por mí', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final c in state.customRoutes) ...[
              _CustomCard(saved: c),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 14),
            Text('De la app', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
          ],
          for (final r in routes) ...[_RouteCard(route: r), const SizedBox(height: 14)],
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
          ValueListenableBuilder(
            valueListenable: state.themeMode,
            builder: (context, mode, _) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.contrast),
              title: const Text('Apariencia'),
              subtitle: Text(themeModeLabel(mode)),
              onTap: () => showAppearance(context),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Créditos de las fotos'),
            onTap: () => showPhotoCredits(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: const Text('Acerca de esta versión'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: appName,
              applicationVersion: 'Versión de prueba 0.7.0',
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

class _CustomCard extends StatelessWidget {
  const _CustomCard({required this.saved});

  final SavedRoute saved;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final chapters = state.chaptersOf(saved);
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => startSavedRoute(context, saved),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 6, 14),
          child: Row(
            children: [
              const Icon(Icons.route, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(saved.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      savedRouteSummary(state, saved),
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    if (chapters != null)
                      Text(
                        chapters.map((c) => c.source.title).join(' · '),
                        style: const TextStyle(fontSize: 13),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Borrar',
                onPressed: () => _confirmDelete(context, state),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppState state) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Borrar «${saved.title}»?'),
        content: const Text('Los sellos que conseguiste con ella se quedan en el pasaporte.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Borrar')),
        ],
      ),
    );
    if (go == true) await state.deleteCustomRoute(saved.id);
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.route});

  final LoadedRoute route;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final stops = route.content.stops;
    final heard = stops.where((s) => state.stamps.containsKey(s.id)).length;
    final marked = stops.where((s) => state.points.containsKey(s.id)).length;
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => RouteDetailPage(route: route))),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 92,
                child: RouteCover(entry: route.entry, kind: BlobKind.pebble, seed: 2, border: 4),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(route.content.title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: heard / stops.length,
                      borderRadius: BorderRadius.circular(4),
                      minHeight: 6,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$heard de ${stops.length} paradas escuchadas'
                      '${marked > 0 ? ' · $marked ${marked == 1 ? 'punto marcado' : 'puntos marcados'}' : ''}',
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
                  Text(p.source, style: monoLabel(size: 10)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
