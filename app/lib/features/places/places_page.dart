import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/routing/route_facts.dart';
import '../../core/services/feedback.dart';
import '../../core/services/location.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/street_map.dart';
import '../../core/ui/theme.dart';
import '../explore/explore_page.dart';
import '../settings/settings_page.dart';
import 'city_places.dart';

/// Lugares: la ciudad por sitios, no por rutas. Cada lugar, con las
/// historias que se cuentan en él o muy cerca («un rincón, muchas
/// historias»), en un mapa y en una lista que se puede ordenar por cercanía.
/// La posición se mira al pedirlo y no se guarda.
class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  final _search = TextEditingController();
  String _query = '';

  /// Dónde está el móvil, si se pidió «Cerca de ti». Solo en memoria.
  GeoPoint? _here;
  bool _locating = false;
  String? _note;
  LocationAccess? _blocked;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _here = null;
      _note = null;
      _blocked = null;
    });
  }

  Future<void> _nearMe(AppState state, City city, List<CityPlace> places) async {
    setState(() {
      _locating = true;
      _note = null;
      _blocked = null;
    });
    final (access, here) = await state.whereAmI(ask: true);
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (access != LocationAccess.granted) {
        _note = 'Sin la ubicación no se puede saber qué lugares tienes cerca.';
        if (access == LocationAccess.deniedForever || access == LocationAccess.serviceDisabled) {
          _blocked = access;
        }
      } else if (here == null) {
        _note = 'No se ha podido saber dónde estás. Prueba otra vez en un momento.';
      } else if (places.every((p) => here.distanceTo(p.point) > 15000)) {
        _note = 'Estás lejos de ${city.name}. Cuando estés allí, verás qué tienes más cerca.';
      } else {
        _here = here;
      }
    });
  }

  void _open(BuildContext context, CityPlace place, City city) =>
      _showPlace(context, place, city, _here?.distanceTo(place.point));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final city = state.city;
    final text = Theme.of(context).textTheme;
    if (city == null) return const SizedBox.shrink();
    final routes = [for (final e in city.routes) ?state.routeOf(e)];
    final places = cityPlaces(routes, state.places, cityName: city.name);
    final map = places.isEmpty ? null : state.places.mapOf(places.first.stops.first.id);
    final q = normalizeForSearch(_query);
    bool hit(String s) => q.split(' ').every(normalizeForSearch(s).contains);
    final here = _here;
    final shown = [
      for (final p in places)
        if (q.isEmpty ||
            hit(p.name) ||
            p.stories.any((s) => hit(s.route.entry.title)) ||
            p.stops.any((s) => hit(s.title)))
          p,
    ];
    if (here != null) {
      shown.sort((a, b) => here.distanceTo(a.point).compareTo(here.distanceTo(b.point)));
    }
    final onMap = shown.isEmpty ? places : shown;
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
            'Un rincón, muchas historias. Cada lugar, con lo que se cuenta en él: '
            'toca uno para verlo.',
            style: TextStyle(fontSize: 16, color: context.inkSoft),
          ),
          if (map != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.ink, width: 1.5),
                ),
                child: StreetMapView(
                  map: map,
                  // Muestra los lugares de la lista: al buscar, solo los que
                  // coinciden.
                  drawing: MapDrawing.places([for (final p in onMap) p.point], map, here: here),
                  interactive: true,
                  animate: false,
                  height: 300,
                  markerRadius: 9,
                  onMarkerTap: (i) => _open(context, onMap[i], city),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          PopSearchField(
            controller: _search,
            hint: 'Busca un lugar o una ruta',
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          // En dos líneas si no caben (texto grande), sin esconder ninguna.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PopPill(
                label: 'Con más historias',
                selected: here == null,
                onTap: () => setState(() => _here = null),
              ),
              PopPill(
                label: _locating ? 'Buscando…' : 'Cerca de ti',
                selected: here != null,
                semanticLabel:
                    'Cerca de ti: ordena por cercanía. Mira tu ubicación una vez '
                    'y no la guarda.',
                onTap: () {
                  if (!_locating && here == null) _nearMe(state, city, places);
                },
              ),
            ],
          ),
          if (_note case final note?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(note, style: TextStyle(fontSize: 14, color: context.inkSoft)),
                  ),
                  if (_blocked case final access?)
                    TextButton(
                      onPressed: () => state.location.openSettings(access),
                      style: TextButton.styleFrom(
                        foregroundColor: context.ink,
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('Abrir ajustes'),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (q.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                shown.length == 1 ? '1 lugar' : '${shown.length} lugares',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          if (shown.isEmpty)
            EmptyNote(
              icon: Icons.wrong_location_outlined,
              title: 'Ningún lugar coincide',
              body: 'Prueba con otro nombre, o con el de una ruta.',
              actionLabel: 'Ver todos los lugares',
              onAction: _clear,
            ),
          for (final p in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PlaceCard(
                place: p,
                heard: p.heardAll(state.stamps),
                distance: here?.distanceTo(p.point),
                onTap: () => _open(context, p, city),
              ),
            ),
          if (places.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Los puntos son aproximados: sirven para orientarse, no para '
              'llegar a la puerta.',
              style: TextStyle(fontSize: 13, color: context.inkSoft),
            ),
          ],
        ],
      ),
    );
  }
}

/// «a 350 m» / «a 1,2 km».
String distanceText(double meters) => meters < 1000
    ? 'a ${(meters / 10).round() * 10} m'
    : 'a ${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

String _routes(int n) => n == 1 ? '1 ruta' : '$n rutas';
String _stops(int n) => n == 1 ? '1 parada' : '$n paradas';

/// Un lugar: cuántas rutas pasan por él, cuáles y, con «Cerca de ti», a qué
/// distancia está.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.heard,
    required this.distance,
    required this.onTap,
  });

  final CityPlace place;
  final bool heard;
  final double? distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = place.stories.length;
    final facts = [
      _routes(n),
      _stops(place.stopCount),
      if (distance case final d?) distanceText(d),
    ].join(' · ');
    final titles = place.stories.map((s) => s.route.entry.title).join(' · ');
    return Semantics(
      button: true,
      label: '${place.name}. $facts. ${heard ? 'Todo escuchado. ' : ''}$titles',
      excludeSemantics: true,
      child: Material(
        color: context.card,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Count(n),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(facts, style: TextStyle(fontSize: 14, color: context.inkSoft)),
                      const SizedBox(height: 6),
                      for (final s in place.stories)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: TopicDot(
                                  color: AppColors.tint(s.route.entry.topic.color),
                                  size: 11,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  s.route.entry.title,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: context.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, left: 4),
                  child: Icon(heard ? Icons.approval : Icons.chevron_right, color: context.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El número de rutas de un lugar, en un círculo lila, como un sello.
class _Count extends StatelessWidget {
  const _Count(this.n);

  final int n;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.boton,
      shape: BoxShape.circle,
      border: Border.all(color: context.ink, width: 1.5),
    ),
    child: Text(
      '$n',
      style: posterStyle(24, color: AppColors.tinta),
      textScaler: TextScaler.noScaling,
    ),
  );
}

/// Lo que se cuenta en un lugar: cada ruta que pasa por él, con sus paradas
/// allí, y el botón para abrirlo en la app de mapas del móvil.
void _showPlace(BuildContext context, CityPlace place, City city, double? distance) {
  final state = AppScope.of(context);
  final n = place.stories.length;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(place.name, style: Theme.of(sheet).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            [
              n == 1 ? 'Aquí o muy cerca pasa 1 ruta' : 'Aquí o muy cerca pasan $n rutas',
              if (distance != null) distanceText(distance),
            ].join(' · '),
            style: TextStyle(fontSize: 15, color: sheet.inkSoft),
          ),
          const SizedBox(height: 14),
          for (final story in place.stories)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StoryCard(
                story: story,
                stamps: state.stamps,
                onTap: () {
                  Navigator.of(sheet).pop();
                  openRoute(context, story.route.entry);
                },
              ),
            ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: () => openInMaps(place.name, point: place.point, city: city.name),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Abrir en la app de mapas'),
          ),
        ],
      ),
    ),
  );
}

/// Una ruta que pasa por el lugar: su temática, su nombre y sus paradas allí,
/// con las ya escuchadas marcadas.
class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story, required this.stamps, required this.onTap});

  final PlaceStory story;
  final Map<String, DateTime> stamps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final entry = story.route.entry;
    return Material(
      color: context.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.ink, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TopicDot(color: AppColors.tint(entry.topic.color), size: 14),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(entry.topic.name, style: TextStyle(fontSize: 13, color: context.inkSoft)),
                    const SizedBox(height: 6),
                    for (final (:stop, :near) in story.stops)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              stamps.containsKey(stop.id)
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 16,
                              color: context.ink,
                              semanticLabel: stamps.containsKey(stop.id)
                                  ? 'Escuchada'
                                  : 'Sin escuchar',
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Parada ${stop.number}: ${stop.title}'
                                '${near ? ' (muy cerca)' : ''}',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.ink),
            ],
          ),
        ),
      ),
    );
  }
}
