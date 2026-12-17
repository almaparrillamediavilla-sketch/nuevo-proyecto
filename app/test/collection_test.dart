import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/collection.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;

void main() {
  final catalog = loadRealCatalog();
  final routes = [for (final e in catalog.playable) (e, loadRealRoute(e.scripts!))];
  final t0 = DateTime(2026, 12, 6, 18);

  PassportCollection collection(Map<String, DateTime> stamps) =>
      PassportCollection.of(catalog: catalog, routes: routes, stamps: stamps);

  test('los niveles: el primer sello ya sube y con una ciudad se llega arriba', () {
    expect([for (final l in passportLevels) l.from], [0, 1, 6, 15, 30, 50]);
    expect(levelFor(0).name, 'Oyente');
    expect(levelFor(1).name, 'Paseante');
    expect(levelFor(5).name, 'Paseante');
    expect(levelFor(6).name, 'Caminante');
    expect(levelFor(68).name, 'Leyenda');
    final all = collection({});
    expect(all.total, greaterThanOrEqualTo(passportLevels.last.from));
    expect(all.nextLevel?.name, 'Paseante');
    expect(
      collection({
        for (final (_, c) in routes)
          for (final s in c.stops) s.id: t0,
      }).nextLevel,
      isNull,
    );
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
    expect(gain.level?.rank, levelFor(content.mainStops.length).rank);
    expect(gain.isEmpty, isFalse);
    // Repetir una ruta ya completa no da nada nuevo.
    final again = PassportGain.between(after, after);
    expect(again.isEmpty, isTrue);
  });
}
