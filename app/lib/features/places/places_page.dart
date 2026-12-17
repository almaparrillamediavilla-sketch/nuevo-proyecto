import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/content/models.dart';
import '../../core/routing/route_facts.dart';
import '../../core/services/feedback.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/theme.dart';
import '../explore/explore_page.dart';
import '../settings/settings_page.dart';

/// Lugares de la ciudad elegida, por ruta. Cada lugar se abre en la app de
/// mapas del móvil; el mapa con calles está en «Ver la ruta».
class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  final _search = TextEditingController();
  String _query = '';
  String? _topicId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _topicId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final city = state.city;
    final text = Theme.of(context).textTheme;
    if (city == null) return const SizedBox.shrink();
    final routes = [for (final e in city.routes) ?state.routeOf(e)];
    final topics = [
      for (final t in state.catalog.topics)
        if (routes.any((r) => r.entry.topic.id == t.id)) t,
    ];
    final q = normalizeForSearch(_query);
    bool hit(String s) => q.split(' ').every(normalizeForSearch(s).contains);
    final groups = <(LoadedRoute, List<StopContent>)>[];
    for (final r in routes) {
      if (_topicId != null && r.entry.topic.id != _topicId) continue;
      final stops = q.isEmpty || hit(r.entry.title)
          ? r.content.stops
          : r.content.stops.where((s) => hit(s.title)).toList();
      if (stops.isNotEmpty) groups.add((r, stops));
    }
    final filtering = q.isNotEmpty || _topicId != null;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              CityPill(
                name: city.name,
                onTap: () async {
                  if (await showCityPicker(context)) _clear();
                },
              ),
              const Spacer(),
              const SettingsButton(),
            ],
          ),
          const SizedBox(height: 16),
          Text('lugares', style: text.displayMedium),
          const SizedBox(height: 8),
          Text(
            'Cada lugar se abre en la app de mapas del móvil. El mapa de cada '
            'ruta, con sus calles, está en «Ver la ruta».',
            style: TextStyle(color: context.inkSoft),
          ),
          const SizedBox(height: 16),
          PopSearchField(
            controller: _search,
            hint: 'Busca un lugar o una ruta',
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 14),
          const SectionLabel('Temática'),
          PillRow(
            children: [
              PopPill(
                label: 'Todas',
                selected: _topicId == null,
                onTap: () => setState(() => _topicId = null),
              ),
              for (final t in topics)
                PopPill(
                  label: t.name,
                  dot: AppColors.tint(t.color),
                  selected: _topicId == t.id,
                  onTap: () => setState(() => _topicId = _topicId == t.id ? null : t.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (filtering)
            Row(
              children: [
                Expanded(
                  child: Text(
                    groups.length == 1 ? '1 ruta' : '${groups.length} rutas',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
                TextButton.icon(
                  onPressed: _clear,
                  style: TextButton.styleFrom(
                    foregroundColor: context.ink,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Quitar filtros'),
                ),
              ],
            ),
          if (groups.isEmpty)
            EmptyNote(
              icon: Icons.wrong_location_outlined,
              title: 'Ningún lugar coincide',
              body: 'Prueba con otro nombre o con otra temática.',
              actionLabel: 'Ver todos los lugares',
              onAction: _clear,
            ),
          for (final (route, stops) in groups) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(14, 2, 10, 6),
              decoration: BoxDecoration(
                color: context.card,
                borderRadius: BorderRadius.circular(24),
              ),
              child: FoldSection(
                // Al buscar se abren las rutas con resultados.
                key: ValueKey('${route.entry.id}-${q.isNotEmpty}'),
                initiallyOpen: q.isNotEmpty,
                leading: TopicDot(color: AppColors.tint(route.entry.topic.color), size: 14),
                title: route.entry.title,
                subtitle:
                    '${route.entry.topic.name} · '
                    '${stops.length == route.content.stops.length ? '' : '${stops.length} de '}'
                    '${route.content.stops.length} lugares',
                child: Column(
                  children: [for (final s in stops) _PlaceRow(route: route, stop: s, city: city)],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

/// Un lugar: número, nombre, si el punto está marcado, qué otras rutas pasan
/// por ahí y el botón para abrirlo en la app de mapas.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.route, required this.stop, required this.city});

  final LoadedRoute route;
  final StopContent stop;
  final City city;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final others = <String>{
      for (final id in state.places.samePlace(stop.id))
        ?state.routeByKey(id.substring(0, id.indexOf('/')))?.entry.title,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: context.ink, width: 1.5),
            ),
            child: Text(
              '${stop.number}',
              style: monoLabel(size: 13, color: context.ink, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stop.optional ? '${stop.title} (opcional)' : stop.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  Text(
                    state.points.containsKey(stop.id)
                        ? 'Punto marcado en tu móvil'
                        : 'Punto sin marcar: se busca por el nombre',
                    style: TextStyle(fontSize: 14, color: context.inkSoft),
                  ),
                  if (others.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(Icons.alt_route, size: 16, color: context.ink),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Aquí o muy cerca pasa también: ${others.join(' · ')}',
                              style: TextStyle(
                                fontSize: 14,
                                color: context.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Abrir ${stop.title} en el mapa',
            icon: Icon(Icons.open_in_new, color: context.ink),
            onPressed: () => openInMaps(stop.title, point: state.points[stop.id], city: city.name),
          ),
        ],
      ),
    );
  }
}
