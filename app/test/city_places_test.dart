import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/ui/street_map.dart';
import 'package:ruta_app/features/places/city_places.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import 'catalog_test.dart' show loadRealCatalog;
import 'city_map_test.dart' show placesWithMap;
import 'content_test.dart' show loadRealRoute;

void main() {
  final catalog = loadRealCatalog();
  final routes = [
    for (final e in catalog.loaded['cordoba']!.routes)
      if (e.scripts != null) LoadedRoute(entry: e, content: loadRealRoute(e.scripts!)),
  ];
  final places = cityPlaces(routes, placesWithMap, cityName: 'Córdoba');
  CityPlace named(String name) => places.singleWhere((p) => p.name == name);

  test('cada parada está en un solo lugar', () {
    final ids = [for (final p in places) ...p.stops.map((s) => s.id)];
    final all = [for (final r in routes) ...r.content.stops.map((s) => s.id)];
    expect(ids.toSet(), all.toSet());
    expect(ids, hasLength(all.length), reason: 'ninguna repetida');
  });

  test('un lugar junta las rutas que pasan por él, sin «(Córdoba)» en el nombre', () {
    final torre = named('Torre de la Malmuerta');
    expect(torre.stories.map((s) => s.route.entry.id), hasLength(3));
    expect(torre.stopCount, 5);
    // Los paréntesis que distinguen dos lugares se quedan.
    expect(places.where((p) => p.name.startsWith('Triunfo de San Rafael (')), hasLength(2));
  });

  test('las paradas que se escuchan cerca, no en el sitio, lo dicen', () {
    final sinagoga = named('Sinagoga de Córdoba');
    final near = [
      for (final s in sinagoga.stories)
        for (final p in s.stops)
          if (p.near) p.stop.id,
    ];
    expect(near, contains('sabios/01-seneca'));
    expect(sinagoga.stories.expand((s) => s.stops).where((p) => !p.near), isNotEmpty);
  });

  test('primero, los lugares por los que pasan más rutas', () {
    for (var i = 1; i < places.length; i++) {
      expect(places[i - 1].stories.length, greaterThanOrEqualTo(places[i].stories.length));
    }
  });

  test('en el mapa, un punto por lugar; encuadra el centro, no Medina Azahara', () {
    final map = placesWithMap.maps.single;
    final drawing = MapDrawing.places([for (final p in places) p.point], map);
    expect(drawing.isPlaces, isTrue);
    expect(drawing.markers, hasLength(places.length));
    expect(drawing.legs, isEmpty);
    final medina = map.project(named('Medina Azahara').point);
    expect(drawing.bounds.contains(medina, 0), isFalse);
    final torre = map.project(named('Torre de la Malmuerta').point);
    expect(drawing.bounds.contains(torre, 0), isTrue);
  });

  test('«tú» solo se dibuja dentro del mapa', () {
    final map = placesWithMap.maps.single;
    final points = [for (final p in places) p.point];
    final inside = named('Plaza de la Corredera').point;
    expect(MapDrawing.places(points, map, here: inside).start, isNotNull);
    const granada = GeoPoint(37.1773, -3.5986);
    expect(MapDrawing.places(points, map, here: granada).start, isNull);
  });
}
