import 'package:flutter_test/flutter_test.dart';
import 'package:trigger_engine/trigger_engine.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/collection.dart';
import 'package:ruta_app/core/content/catalog.dart';
import 'package:ruta_app/core/content/models.dart';
import 'package:ruta_app/core/services/storage.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeLocation;

void main() {
  final catalog = loadRealCatalog();
  final routes = [for (final e in catalog.playable) (e, loadRealRoute(e.scripts!))];
  final t0 = DateTime(2026, 12, 6, 18);

  PassportCollection collection(Map<String, DateTime> stamps) =>
      PassportCollection.of(catalog: catalog, routes: routes, stamps: stamps);

  test('lo que pide cada nivel es una parte de las paradas de la ciudad', () {
    expect(levelSteps(64), [0, 1, 7, 16, 32, 64]);
    expect(levelSteps(100), [0, 1, 10, 25, 50, 100]);
    expect(levelSteps(400), [0, 1, 40, 100, 200, 400]);
    // Con muy pocas paradas, cada nivel sigue pidiendo una más, hasta todas.
    for (var total = 1; total <= 300; total++) {
      final steps = levelSteps(total);
      expect(steps.last, total, reason: '$total');
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i] > steps[i - 1] || steps[i] == total, isTrue, reason: '$total: $steps');
      }
    }
  });

  test('en una ciudad: el primer sello ya sube y con todas sus rutas se llega arriba', () {
    final none = collection({}).cityOf('cordoba')!;
    expect(none.level.name, 'Oyente');
    expect(none.nextLevel?.name, 'Paseante');
    expect(none.toNext, 1);
    final mainTotal = routes.fold<int>(0, (n, r) => n + r.$2.mainStops.length);
    expect(none.mainTotal, mainTotal);
    expect(none.steps, levelSteps(mainTotal));

    final first = collection({routes.first.$2.mainStops.first.id: t0}).cityOf('cordoba')!;
    expect(first.level.name, 'Paseante');

    final all = collection({
      for (final (_, c) in routes)
        for (final s in c.mainStops) s.id: t0,
    }).cityOf('cordoba')!;
    expect(all.level.name, 'Leyenda');
    expect(all.nextLevel, isNull);
    expect(all.open, 0);
  });

  test('con más rutas, cada nivel pide más paradas y el nivel no se pierde', () {
    // La ciudad «de antes»: las diez primeras rutas, todas escuchadas.
    final old = routes.take(10).toList();
    final heard = {
      for (final (_, c) in old)
        for (final s in c.mainStops) s.id: t0,
    };
    final before = PassportCollection.of(
      catalog: catalog,
      routes: old,
      stamps: heard,
    ).cityOf('cordoba')!;
    expect(before.level.name, 'Leyenda');

    // Llegan las demás rutas: los números crecen solos.
    final grown = PassportCollection.of(
      catalog: catalog,
      routes: routes,
      stamps: heard,
    ).cityOf('cordoba')!;
    expect(grown.steps.last, greaterThan(before.steps.last));
    expect(grown.level.rank, lessThan(5), reason: 'sin guardar, bajaría');

    // Con el nivel guardado, se conserva y quedan rutas por sellar.
    final kept = PassportCollection.of(
      catalog: catalog,
      routes: routes,
      stamps: heard,
      held: {'cordoba': before.level.rank},
    ).cityOf('cordoba')!;
    expect(kept.level.name, 'Leyenda');
    expect(kept.nextLevel, isNull);
    expect(kept.open, routes.length - old.length);
  });

  test('cada ciudad tiene su página y su nivel', () {
    // Dos ciudades de prueba con las rutas reales repartidas.
    final half = routes.length ~/ 2;
    City city(String id, Iterable<(RouteEntry, RouteContent)> rs) => City(
      ref: CityRef(id: id, name: id, region: '', status: CityStatus.active),
      tagline: '',
      routes: [for (final (e, _) in rs) e],
    );
    final a = city('a', routes.take(half));
    final b = city('b', routes.skip(half));
    final two = Catalog(topics: catalog.topics, cities: [a.ref, b.ref], loaded: {'a': a, 'b': b});
    final stamps = {for (final s in routes.first.$2.mainStops) s.id: t0};
    final c = PassportCollection.of(catalog: two, routes: routes, stamps: stamps);
    expect(c.cities.map((x) => x.city.id), ['a', 'b']);
    expect(c.cityOf('a')!.level.rank, greaterThan(0));
    expect(c.cityOf('b')!.level.name, 'Oyente');
    expect(c.visitedCities, 1);
    expect(c.cityOf('a')!.steps, levelSteps(c.cityOf('a')!.mainTotal));
    expect(
      c.cityOf('a')!.mainTotal + c.cityOf('b')!.mainTotal,
      routes.fold<int>(0, (n, r) => n + r.$2.mainStops.length),
    );
  });

  test('los niveles de antes: quien los tenía no baja', () {
    expect(legacyRank(0), 0);
    expect(legacyRank(1), 1);
    expect(legacyRank(6), 2);
    expect(legacyRank(49), 4);
    expect(legacyRank(68), 5);
  });

  test('el sello de ruta pide las paradas no opcionales, no las opcionales', () {
    final (entry, content) = routes.firstWhere(
      (r) => r.$2.stops.length > r.$2.mainStops.length,
      orElse: () => routes.first,
    );
    final main = {for (final s in content.mainStops) s.id: t0};
    final seal = collection(main).seals.firstWhere((s) => s.entry.id == entry.id);
    expect(seal.complete, isTrue);
    expect(seal.completedAt, t0);
    final short = {...main}..remove(content.mainStops.last.id);
    final open = collection(short).seals.firstWhere((s) => s.entry.id == entry.id);
    expect(open.complete, isFalse);
    expect(open.missing, 1);
  });

  test('cuenta por ciudad y temática, e ignora sellos de paradas que ya no existen', () {
    final c = collection({'no-existe/1': t0});
    expect(c.stamps, 0);
    expect(c.cities.single.city.name, 'Córdoba');
    expect(c.seals.length, routes.length);
    expect(c.topics.length, catalog.topics.length);
    expect(c.total, routes.fold<int>(0, (n, r) => n + r.$2.stops.length));
  });

  test('«casi lo tienes»: la ruta empezada a la que menos le falta', () {
    final long = routes.reduce((a, b) => a.$2.mainStops.length >= b.$2.mainStops.length ? a : b);
    final other = routes.firstWhere((r) => r.$1.id != long.$1.id && r.$2.mainStops.length >= 3);
    // A la larga le falta una; a la otra le faltan más, aunque su sello es
    // más reciente.
    final stamps = <String, DateTime>{
      for (final s in long.$2.mainStops.skip(1)) s.id: t0,
      other.$2.mainStops.first.id: t0.add(const Duration(days: 1)),
    };
    expect(collection(stamps).closest?.entry.id, long.$1.id);
  });

  test('lo conseguido en un recorrido: sello de ruta y nivel nuevo', () {
    final (entry, content) = routes.first;
    final before = collection({});
    final after = collection({for (final s in content.mainStops) s.id: t0});
    final gain = PassportGain.between(before, after);
    expect([for (final s in gain.completed) s.entry.id], [entry.id]);
    expect(gain.level?.city.id, 'cordoba');
    expect(gain.level?.level, after.cityOf('cordoba')!.level);
    expect(gain.level!.level.rank, greaterThan(0));
    expect(gain.isEmpty, isFalse);
    // Repetir una ruta ya completa no da nada nuevo.
    final again = PassportGain.between(after, after);
    expect(again.isEmpty, isTrue);
  });

  group('guardado en el móvil', () {
    Future<AppState> load(MemoryStorage storage) async {
      final state = AppState(storage: storage, location: FakeLocation());
      await state.load(
        catalog: () async => catalog,
        route: (entry) async => loadRealRoute(entry.scripts!),
      );
      return state;
    }

    test('se guarda el nivel de cada ciudad al subir', () async {
      final storage = MemoryStorage()..levels = {};
      final state = await load(storage);
      expect(storage.levels, isEmpty, reason: 'sin sellos no hay nada que guardar');
      for (final s in routes.first.$2.mainStops) {
        await storage.addStamp(s.id, t0);
      }
      await state.refresh();
      final rank = state.collection().cityOf('cordoba')!.level.rank;
      expect(rank, greaterThan(0));
      expect(storage.levels, {'cordoba': rank});
    });

    test('al abrir, se borran los puntos de llegada de versiones anteriores', () async {
      // Hasta la 0.15, «Ya estoy aquí» guardaba dónde estaba el móvil, aunque
      // se estuviera probando la ruta desde casa.
      final storage = MemoryStorage()
        ..points['pilot-r1/01-torre-de-la-malmuerta'] = const GeoPoint(37.9, -4.8);
      await load(storage);
      expect(storage.points, isEmpty);
    });

    test('el nivel guardado no baja aunque falten sellos para él', () async {
      final storage = MemoryStorage()..levels = {'cordoba': 4};
      final state = await load(storage);
      expect(state.collection().cityOf('cordoba')!.level.name, 'Guía');
      expect(storage.levels, {'cordoba': 4});
    });

    test('al venir de la 0.14, se conserva el nivel que daban los números de antes', () async {
      // 30 sellos eran Guía; con las proporciones de ahora serían menos.
      final storage = MemoryStorage();
      final stops = [for (final (_, c) in routes) ...c.mainStops].take(30);
      for (final s in stops) {
        storage.stamps[s.id] = t0;
      }
      final state = await load(storage);
      expect(state.collection().cityOf('cordoba')!.level.name, 'Guía');
      expect(storage.levels, {'cordoba': 4});
    });
  });
}
