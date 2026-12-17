import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../../core/app_state.dart';
import '../../core/content/models.dart';
import '../../core/content/places.dart';

/// Una parada de una ruta que se cuenta en un lugar. Con [near], se escucha
/// muy cerca, no en el lugar mismo.
typedef PlaceStop = ({StopContent stop, bool near});

/// Una ruta que pasa por un lugar, con sus paradas allí.
class PlaceStory {
  const PlaceStory(this.route, this.stops);

  final LoadedRoute route;
  final List<PlaceStop> stops;
}

/// Un lugar de la ciudad y las historias que se cuentan en él o muy cerca:
/// «un rincón, muchas historias». Se agrupan las paradas que comparten el
/// punto de `places.json` (el mismo `ref`).
class CityPlace {
  const CityPlace({
    required this.id,
    required this.name,
    required this.point,
    required this.stories,
  });

  final String id;
  final String name;
  final GeoPoint point;

  /// Una por ruta, en el orden del catálogo.
  final List<PlaceStory> stories;

  int get stopCount => stories.fold(0, (n, s) => n + s.stops.length);

  Iterable<StopContent> get stops => stories.expand((s) => s.stops.map((p) => p.stop));

  /// Todas sus paradas tienen sello.
  bool heardAll(Map<String, DateTime> stamps) => stops.every((s) => stamps.containsKey(s.id));
}

/// Los lugares de [routes], primero los que tienen más rutas. Las paradas
/// sin punto se quedan fuera: no se pueden situar.
List<CityPlace> cityPlaces(
  List<LoadedRoute> routes,
  StopPlaces places, {
  required String cityName,
}) {
  final byPlace = <String, Map<LoadedRoute, List<PlaceStop>>>{};
  final names = <String, String>{};
  final points = <String, GeoPoint>{};
  for (final r in routes) {
    for (final s in r.content.stops) {
      final point = places.of(s.id);
      if (point == null) continue;
      final ref = places.refs[s.id];
      final id = ref ?? s.id;
      names[id] ??= ref == null ? s.title : _nameOf(ref, cityName);
      // El punto del lugar mismo, si alguna parada está en él.
      if (!places.near.contains(s.id) || !points.containsKey(id)) points[id] = point;
      byPlace.putIfAbsent(id, () => {}).putIfAbsent(r, () => []).add((
        stop: s,
        near: places.near.contains(s.id),
      ));
    }
  }
  final out = [
    for (final MapEntry(key: id, value: stories) in byPlace.entries)
      CityPlace(
        id: id,
        name: names[id]!,
        point: points[id]!,
        stories: [for (final e in stories.entries) PlaceStory(e.key, e.value)],
      ),
  ];
  out.sort((a, b) {
    final byRoutes = b.stories.length.compareTo(a.stories.length);
    if (byRoutes != 0) return byRoutes;
    final byStops = b.stopCount.compareTo(a.stopCount);
    return byStops != 0 ? byStops : a.name.compareTo(b.name);
  });
  return out;
}

/// «Torre de la Malmuerta (Córdoba)» → «Torre de la Malmuerta». Los demás
/// paréntesis distinguen lugares y se quedan.
String _nameOf(String ref, String cityName) {
  final suffix = ' ($cityName)';
  return ref.endsWith(suffix) ? ref.substring(0, ref.length - suffix.length) : ref;
}
