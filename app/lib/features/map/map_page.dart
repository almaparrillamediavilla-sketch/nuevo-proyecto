import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/services/feedback.dart';

/// Lugares de la ruta. El mapa propio (sin conexión) llegará más adelante;
/// mientras, cada lugar se abre en la app de mapas del móvil.
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  String? _routeId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final routes = state.playableRoutes;
    if (routes.isEmpty) return const SizedBox.shrink();
    final loaded = routes.firstWhere((r) => r.entry.id == _routeId, orElse: () => routes.first);
    final route = loaded.content;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('mapa', style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 8),
          Text(
            'El mapa de la ciudad sin conexión está en preparación. Mientras, '
            'abre cada lugar en la app de mapas del móvil.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          if (routes.length > 1)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in routes)
                  ChoiceChip(
                    label: Text(r.entry.title),
                    selected: r == loaded,
                    onSelected: (_) => setState(() => _routeId = r.entry.id),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          Text(route.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final s in route.stops)
            Card(
              elevation: 0,
              color: scheme.surfaceContainer,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: Text('${s.number}'),
                ),
                title: Text(s.optional ? '${s.title} (opcional)' : s.title),
                subtitle: Text(
                  state.points.containsKey(s.id)
                      ? 'Punto marcado en tu móvil'
                      : 'Punto sin marcar: se busca por el nombre',
                ),
                trailing: IconButton(
                  tooltip: 'Abrir en el mapa',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => openInMaps(s.title, point: state.points[s.id]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
