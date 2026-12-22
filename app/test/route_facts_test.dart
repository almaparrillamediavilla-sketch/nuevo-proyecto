import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/routing/route_facts.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;

void main() {
  final catalog = loadRealCatalog();
  final cordoba = catalog.loaded['cordoba']!;
  final places = StopPlaces.parse(
    jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
        as Map<String, Object?>,
  );
  final facts = [
    for (final e in cordoba.routes)
      RouteFacts.of(
        e,
        city: cordoba,
        content: e.scripts == null ? null : loadRealRoute(e.scripts!),
        places: places,
      ),
  ];
  RouteFacts byTitle(String t) => facts.firstWhere((f) => f.entry.title == t);

  test('buscar no distingue tildes ni mayúsculas', () {
    expect(normalizeForSearch('Córdoba, ¡PAÑUELO!'), 'cordoba panuelo');
    final r1 = byTitle('Lo que se cuenta y lo que se sabe');
    expect(r1.matchesText('malmuerta'), isTrue);
    expect(r1.matchesText('MALMUERTA cordoba'), isTrue);
    expect(r1.matchesText('malmu'), isTrue, reason: 'vale la palabra a medias');
    expect(r1.matchesText('sevilla'), isFalse);
  });

  test('se busca por título, frase, temática y lugares', () {
    final f = facts.first;
    expect(f.matchesText(f.entry.title.split(' ').last), isTrue);
    expect(f.matchesText(f.entry.topic.name), isTrue);
    expect(f.matchesText(f.entry.places.first.name.split(' ').last), isTrue);
    expect(f.matchesText(f.entry.pitch.split(' ').firstWhere((w) => w.length > 5)), isTrue);
  });

  test('una búsqueda por lugar encuentra todas las rutas que pasan por él', () {
    final hits = facts.where(RouteFilter.none.withText('corredera').matches).toList();
    expect(hits.length, greaterThan(1));
    for (final h in hits) {
      expect(h.keywords, contains('corredera'));
    }
  });

  test('los filtros de temática y duración se suman', () {
    final misterio = cordoba.routes.first.topic.id;
    final byTopic = facts.where(RouteFilter.none.withTopic(misterio).matches).toList();
    expect(byTopic, isNotEmpty);
    expect(byTopic.every((f) => f.entry.topic.id == misterio), isTrue);
    const short = RouteFilter(duration: DurationBand.upTo20);
    final both = facts.where(short.withTopic(misterio).matches).toList();
    expect(both.every((f) => f.entry.topic.id == misterio && f.total!.inMinutes <= 20), isTrue);
    expect(both.length, lessThanOrEqualTo(byTopic.length));
  });

  test('cada ruta cae en un solo tramo de duración', () {
    for (final f in facts.where((f) => f.total != null)) {
      final bands = DurationBand.values.where((b) => b.contains(f.total!));
      expect(bands, hasLength(1), reason: f.entry.title);
    }
    expect(DurationBand.upTo20.contains(const Duration(minutes: 20)), isTrue);
    expect(DurationBand.from20to40.contains(const Duration(minutes: 20)), isFalse);
    expect(DurationBand.over60.contains(const Duration(minutes: 61)), isTrue);
  });

  test('la duración total suma escuchar, mirar y caminar', () {
    final r1 = byTitle('Lo que se cuenta y lo que se sabe');
    expect(r1.total, greaterThan(r1.content!.totalDuration));
    expect(r1.stops, r1.content!.mainStops.length);
    expect(r1.optionalStops, r1.content!.stops.length - r1.content!.mainStops.length);
  });

  test('el inicio es el primer lugar, sin la explicación', () {
    for (final f in facts) {
      expect(f.start, isNotNull);
      expect(f.start, isNot(contains(':')));
      expect(f.entry.places.first.name, startsWith(f.start!));
    }
  });

  test('el progreso cuenta las paradas principales y sabe cuál sigue', () {
    final route = loadRealRoute();
    final main = route.mainStops;
    final t = DateTime(2026, 12, 6);
    expect(RouteProgress.of(route, {}).started, isFalse);
    final half = RouteProgress.of(route, {main.first.id: t});
    expect(half.inProgress, isTrue);
    expect(half.heard, 1);
    expect(half.next!.id, main[1].id);
    final done = RouteProgress.of(route, {for (final s in main) s.id: t});
    expect(done.finished, isTrue, reason: 'las opcionales no hacen falta para terminar');
    expect(done.next, isNull);
  });
}
