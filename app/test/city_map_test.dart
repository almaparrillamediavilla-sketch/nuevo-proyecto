import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/maps/city_map.dart';
import 'package:ruta_app/core/routing/route_builder.dart';
import 'package:ruta_app/core/routing/route_plan.dart';

import 'content_test.dart' show loadRealRoute;
import 'route_builder_test.dart' show realCandidates;

/// El mapa de calles real y los puntos de las paradas, como los carga la app.
final cityMap = CityMap.parse(
  jsonDecode(File('../content/cities/cordoba/map.json').readAsStringSync()) as Map<String, Object?>,
);
final placesWithMap = StopPlaces.parse(
  jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
      as Map<String, Object?>,
).withMap(cityMap);

void main() {
  test('el móvil calcula por las calles los mismos metros que trae el mapa', () {
    final watch = Stopwatch()..start();
    var legs = 0;
    for (final c in realCandidates) {
      final stops = c.content.stops;
      for (var i = 1; i < stops.length; i++) {
        final a = stops[i - 1].id, b = stops[i].id;
        final path = cityMap.route(placesWithMap.of(a)!, placesWithMap.of(b)!);
        expect(path, isNotNull, reason: '$a → $b');
        expect(path!.meters, closeTo(cityMap.stopMeters(a, b)!, 1), reason: '$a → $b');
        // El dibujo mide lo mismo que la cifra.
        var drawn = 0.0;
        for (var k = 1; k < path.points.length; k++) {
          final p = path.points[k - 1], q = path.points[k];
          drawn += math.sqrt((p.x - q.x) * (p.x - q.x) + (p.y - q.y) * (p.y - q.y));
        }
        expect(drawn, closeTo(path.meters, 1.5), reason: '$a → $b');
        legs++;
      }
    }
    expect(legs, greaterThan(40));
    // ignore: avoid_print
    print('$legs tramos en ${watch.elapsedMilliseconds} ms');
  });

  test('por las calles se anda más que en línea recta y menos que dando un rodeo enorme', () {
    for (final c in realCandidates) {
      final stops = c.content.stops;
      for (var i = 1; i < stops.length; i++) {
        final a = placesWithMap.of(stops[i - 1].id)!, b = placesWithMap.of(stops[i].id)!;
        final street = walkingBetween(placesWithMap, stops[i - 1].id, stops[i].id);
        final straight = a.distanceTo(b);
        if (straight < 30) continue;
        expect(street, greaterThan(straight * 0.8), reason: stops[i].id);
        expect(street, lessThan(straight * 2.5 + 150), reason: stops[i].id);
      }
    }
  });

  test('cada parada está a menos de 150 m de una calle del mapa', () {
    for (final c in realCandidates) {
      for (final s in c.content.stops) {
        final snap = cityMap.snap(cityMap.project(placesWithMap.of(s.id)!));
        expect(snap.offset, lessThan(150), reason: s.id);
      }
    }
  });

  test('las cifras de la ruta usan el camino por las calles', () {
    final c = realCandidates.first;
    final plan = RoutePlan.of(c.content, places: placesWithMap);
    final stops = c.content.stops;
    expect(plan.stops[1].meters, cityMap.stopMeters(stops[0].id, stops[1].id));
  });

  test('sin camino por las calles, la estimación de siempre', () {
    final far = placesWithMap.of(realCandidates.first.content.stops.first.id)!;
    // Una parada de Medina Azahara y otra del centro: zonas distintas del mapa.
    final medina = placesWithMap.of('qurtuba/01-la-ciudad-brillante');
    if (medina == null) return;
    final id = realCandidates.first.content.stops.first.id;
    expect(
      walkingBetween(placesWithMap, 'qurtuba/01-la-ciudad-brillante', id),
      walkingMeters(medina, far),
    );
  });

  group('Granada, aún propuesta: los puntos y el mapa de sus rutas escritas', () {
    final dir = '../content/cities/granada';
    final map = CityMap.parse(
      jsonDecode(File('$dir/map.json').readAsStringSync()) as Map<String, Object?>,
    );
    final places = StopPlaces.parse(
      jsonDecode(File('$dir/places.json').readAsStringSync()) as Map<String, Object?>,
    ).withMap(map);
    final routes = [
      for (final r
          in (jsonDecode(File('$dir/city.json').readAsStringSync()) as Map)['routes'] as List)
        if ((r as Map)['scripts'] case final String key) loadRealRoute(key, 'granada'),
    ];

    test('cada parada tiene su punto, dentro de Granada y cerca de una calle', () {
      expect(routes, isNotEmpty);
      for (final r in routes) {
        for (final s in r.stops) {
          final p = places.of(s.id);
          expect(p, isNotNull, reason: s.id);
          expect(p!.latitude, inInclusiveRange(37.15, 37.20), reason: s.id);
          expect(p.longitude, inInclusiveRange(-3.62, -3.56), reason: s.id);
          expect(map.snap(map.project(p)).offset, lessThan(150), reason: s.id);
        }
      }
    });

    test('el móvil calcula por las calles los mismos metros que trae el mapa', () {
      for (final r in routes) {
        for (var i = 1; i < r.stops.length; i++) {
          final a = r.stops[i - 1].id, b = r.stops[i].id;
          final path = map.route(places.of(a)!, places.of(b)!);
          expect(path, isNotNull, reason: '$a → $b');
          expect(path!.meters, closeTo(map.stopMeters(a, b)!, 1), reason: '$a → $b');
          final straight = places.of(a)!.distanceTo(places.of(b)!);
          // Las pistas de una misión comparten punto: ahí los dos miden 0.
          expect(path.meters, greaterThanOrEqualTo(straight * 0.8), reason: '$a → $b');
          expect(path.meters, lessThan(straight * 2.5 + 150), reason: '$a → $b');
        }
      }
    });
  });
}
