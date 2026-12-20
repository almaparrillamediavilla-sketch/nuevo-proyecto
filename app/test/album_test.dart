import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/album.dart';
import 'package:ruta_app/core/collection.dart';
import 'package:ruta_app/core/content/album_art.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/services/storage.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'city_map_test.dart' show placesWithMap;
import 'content_test.dart' show loadRealRoute;

void main() {
  final catalog = loadRealCatalog();
  final routes = [for (final e in catalog.playable) (e, loadRealRoute(e.scripts!))];
  final t0 = DateTime(2026, 12, 6, 18);

  CityAlbum album(
    Map<String, DateTime> stamps, {
    Map<String, DateTime> cromos = const {},
    AlbumArt art = AlbumArt.empty,
    StopPlaces places = StopPlaces.empty,
    Map<String, String>? seen,
  }) => CityAlbum.of(
    PassportCollection.of(catalog: catalog, routes: routes, stamps: stamps).cityOf('cordoba')!,
    cromos: cromos,
    art: art,
    places: places,
    seen: seen,
  );

  test('una página por ruta y un cromo por parada, numerados de corrido', () {
    final a = album({});
    expect(a.pages, hasLength(routes.length));
    final stops = routes.fold<int>(0, (n, r) => n + r.$2.stops.length);
    expect(a.total, stops);
    expect([for (final s in a.slots) s.number], [for (var i = 1; i <= stops; i++) i]);
    expect(a.pages.first.number, 2, reason: 'la 1 es la portada');
    expect(a.slots.every((s) => s.state == CromoState.missing), isTrue);
    expect(a.illustrated, 0);
  });

  test('escuchada desde otro sitio, a lápiz; escuchada allí, en color', () {
    final game = album({}).pageOf('cor.exp.mision-malmuerta')!;
    final [first, second, ...] = game.slots;
    final a = album(
      {first.stop.id: t0, second.stop.id: t0},
      cromos: {first.stop.id: t0.add(const Duration(minutes: 5))},
    );
    final page = a.pageOf('cor.exp.mision-malmuerta')!;
    expect(page.slots[0].state, CromoState.color);
    expect(page.slots[0].at, t0.add(const Duration(minutes: 5)));
    expect(page.slots[1].state, CromoState.sketch);
    expect(page.slots[1].at, t0);
    expect(page.colored, 1);
    expect(page.sketched, 1);
    expect(page.full, isFalse);
    expect(a.colored, 1);
    expect(a.pasted, 2);
  });

  test('pegatinas: una por temática y una por nivel, que se ganan sin ir a ningún sitio', () {
    final none = album({});
    final topics = {for (final (e, _) in routes) e.topic.id};
    expect(none.stickers, hasLength(topics.length + passportLevels.length - 1));
    expect(none.earnedStickers, 0);

    final game = routes.firstWhere((r) => r.$1.id == 'cor.exp.mision-malmuerta');
    final a = album({for (final s in game.$2.mainStops) s.id: t0});
    final topic = a.stickers.firstWhere((s) => s.id == 'topic:${game.$1.topic.id}');
    expect(topic.earned, isTrue, reason: 'ruta completa de su temática');
    expect(a.stickers.firstWhere((s) => s.id == 'level:1').earned, isTrue);
    expect(a.stickers.firstWhere((s) => s.id == 'level:5').earned, isFalse);
  });

  test('las ilustraciones salen de album.json; la que falta, se dibuja', () {
    final ids = [for (final s in album({}).pageOf('cor.exp.mision-malmuerta')!.slots) s.stop.id];
    final art = AlbumArt.parse(
      {
        'made': 'Google Flow',
        'cromos': [
          {'stop': ids.first, 'file': 'mm-01.webp'},
        ],
        'stickers': [
          {'id': 'level:1', 'file': 'nivel-1.webp'},
        ],
        'pages': [
          {'route': 'mision-malmuerta', 'file': 'fondo-mm.webp'},
        ],
      },
      dir: 'assets/content/album',
      city: 'cordoba',
    );
    final a = album({}, art: art);
    final page = a.pageOf('cor.exp.mision-malmuerta')!;
    expect(page.slots.first.art?.asset, 'assets/content/album/cordoba--mm-01.webp');
    expect(page.slots.first.art?.made, 'Google Flow');
    expect(page.slots[1].art, isNull);
    expect(a.illustrated, 1);
    expect(
      a.stickers.firstWhere((s) => s.id == 'level:1').art,
      'assets/content/album/cordoba--nivel-1.webp',
    );
    // El fondo hecho para la página; las demás llevan su escena dibujada.
    expect(a.backgroundOf(page), 'assets/content/album/cordoba--fondo-mm.webp');
    expect(a.backgroundOf(a.pages.firstWhere((p) => p != page)), isNull);
    expect(
      () => AlbumArt.parse(
        {
          'pages': [
            {'route': 'r', 'file': 'a.webp'},
            {'route': 'r', 'file': 'b.webp'},
          ],
        },
        dir: 'd',
        city: 'c',
      ),
      throwsFormatException,
    );
    expect(
      () => AlbumArt.parse(
        {
          'cromos': [
            {'stop': ids.first, 'file': 'a.webp'},
            {'stop': ids.first, 'file': 'b.webp'},
          ],
        },
        dir: 'd',
        city: 'c',
      ),
      throwsFormatException,
    );
  });

  test('un sitio con varias rutas: un cromo por historia y su pegatina al juntarlos', () {
    final none = album({}, places: placesWithMap);
    // Solo los sitios por los que pasa más de una ruta.
    expect(none.places, isNotEmpty);
    for (final p in none.places) {
      expect(p.routesIn(none).length, greaterThan(1), reason: p.name);
    }
    final torre = none.places.singleWhere((p) => p.name == 'Torre de la Malmuerta');
    expect(torre.routesIn(none), hasLength(3));
    expect(torre.slots, hasLength(5), reason: 'cada historia, un cromo');
    // Primero los sitios de más rutas.
    final counts = [for (final p in none.places) p.routesIn(none).length];
    expect(counts, [...counts]..sort((a, b) => b.compareTo(a)));
    // Cada cromo sabe su sitio.
    for (final s in torre.slots) {
      expect(none.placeOf(s)?.id, torre.id);
    }
    // La pegatina del sitio va antes que las de temática y nivel.
    expect(none.stickers.first.id, 'place:${none.places.first.id}');
    final own = none.stickers.singleWhere((s) => s.id == 'place:${torre.id}');
    expect(own.title, 'Torre de la Malmuerta');
    expect(own.place, isNotNull);
    expect(own.how, startsWith('Consigue sus 5 cromos: aquí se cuentan historias de «'));
    expect(own.earned, isFalse);
    // Con cuatro de cinco, aún no; con los cinco, a lápiz o en color, sí.
    final ids = [for (final s in torre.slots) s.stop.id];
    final four = album({for (final id in ids.skip(1)) id: t0}, places: placesWithMap);
    expect(four.stickers.singleWhere((s) => s.id == own.id).earned, isFalse);
    final all = album({for (final id in ids) id: t0}, places: placesWithMap);
    expect(all.stickers.singleWhere((s) => s.id == own.id).earned, isTrue);
  });

  test('lo nuevo: lo conseguido o puesto en color desde la última vez que se miró', () {
    final page = album({}).pageOf('cor.exp.mision-malmuerta')!;
    final [first, second, ...] = page.slots;
    // Sin lo visto (aún no se ha cargado), nada es nuevo.
    expect(album({first.stop.id: t0}).news, 0);
    // Visto vacío: el cromo a lápiz y la pegatina de Paseante son nuevos.
    final a = album({first.stop.id: t0}, seen: {});
    expect(a.pageOf(page.seal.entry.id)!.slots.first.isNew, isTrue);
    expect(a.pageOf(page.seal.entry.id)!.news, 1);
    expect(a.newStickers, 1);
    expect(a.news, 2);
    expect(a.states, {first.stop.id: 'sketch', 'level:1': 'earned'});
    // Una vez visto, deja de serlo; al ponerse en color, vuelve a serlo.
    expect(album({first.stop.id: t0}, seen: a.states).news, 0);
    final colored = album(
      {first.stop.id: t0, second.stop.id: t0},
      cromos: {first.stop.id: t0},
      seen: a.states,
    );
    final slots = colored.pageOf(page.seal.entry.id)!.slots;
    expect(slots[0].isNew, isTrue, reason: 'de lápiz a color');
    expect(slots[1].isNew, isTrue, reason: 'recién conseguido');
    expect(colored.newStickers, 0);
  });

  test('lo visto se guarda en el móvil', () async {
    final storage = MemoryStorage();
    expect(await storage.loadSeen(), isNull);
    await storage.saveSeen({'r/01': 'color'});
    expect(await storage.loadSeen(), {'r/01': 'color'});
  });

  test('el cromo guarda la primera fecha en que se consiguió', () async {
    final storage = MemoryStorage();
    await storage.addCromo('r/01', t0);
    await storage.addCromo('r/01', t0.add(const Duration(days: 3)));
    expect(await storage.loadCromos(), {'r/01': t0});
  });

  test('acabados: los de album.json, y los de las pegatinas según su clase', () {
    final a = album({}, art: realAlbumArt, places: placesWithMap);
    final slots = [for (final p in a.pages) ...p.slots];
    final special = slots.where((s) => s.finish.special).toList();
    // Uno de cada tres, más o menos: especiales, pero no raros.
    expect(special.length, inInclusiveRange(slots.length ~/ 4, slots.length ~/ 2));
    for (final f in Finish.values.where((f) => f.special)) {
      expect(special.any((s) => s.finish == f), isTrue, reason: f.name);
    }
    expect(
      slots.firstWhere((s) => s.stop.id == 'pilot-r1/01-torre-de-la-malmuerta').finish,
      Finish.holo,
    );
    expect(
      slots.firstWhere((s) => s.stop.id == 'mision-malmuerta/02-pista-la-lapida').finish,
      Finish.gold,
    );
    expect(a.stickers.where((s) => s.place != null).map((s) => s.finish).toSet(), {Finish.holo});
    expect(a.stickers.where((s) => s.topic != null).map((s) => s.finish).toSet(), {Finish.glitter});
    final levels = a.stickers.where((s) => s.level != null).toList();
    expect(levels.last.finish, Finish.gold);
    expect(levels[levels.length - 2].finish, Finish.silver);
    expect(levels.first.finish, Finish.shine);
    expect(
      () => AlbumArt.parse(
        {
          'cromos': [
            {'stop': 'x/y', 'finish': 'diamante'},
          ],
        },
        dir: 'd',
        city: 'c',
      ),
      throwsFormatException,
    );
  });

  test('pegatinas: ninguna cuadrada; con dibujo, troqueladas por la silueta', () {
    final plain = album({}, places: placesWithMap);
    expect(plain.stickers.map((s) => s.shape), isNot(contains(StickerShape.dieCut)));
    expect(plain.stickers.map((s) => s.shape).toSet().length, greaterThanOrEqualTo(5));
    final art = AlbumArt.parse(
      {
        'stickers': [
          {'id': 'level:5', 'file': 'nivel-5.webp'},
          {'id': 'topic:misterio', 'file': 'tema-misterio.webp', 'shape': 'circulo'},
          {'id': 'level:1', 'shape': 'corazon'},
        ],
      },
      dir: 'd',
      city: 'c',
    );
    final drawn = album({}, art: art, places: placesWithMap);
    AlbumSticker of(String id) => drawn.stickers.firstWhere((s) => s.id == id);
    expect(of('level:5').shape, StickerShape.dieCut);
    expect(of('level:5').art, 'd/c--nivel-5.webp');
    // album.json puede elegir otra forma, con dibujo o sin él.
    expect(of('topic:misterio').shape, StickerShape.circle);
    expect(of('level:1').shape, StickerShape.heart);
    for (final bad in [
      {'id': 'level:1', 'shape': 'cuadrado'},
      {'id': 'level:1'},
    ]) {
      expect(
        () => AlbumArt.parse(
          {
            'stickers': [
              {'id': 'level:1'},
              bad,
            ],
          },
          dir: 'd',
          city: 'c',
        ),
        throwsFormatException,
      );
    }
  });

  test('cada cromo y cada pegatina tiene su prompt de Flow', () {
    Map<String, Object?> read(String path) =>
        jsonDecode(File('../tools/album/$path').readAsStringSync()) as Map<String, Object?>;
    // Lo de la ciudad y, aparte, las pegatinas de temática y de nivel, que
    // son las mismas en todas.
    final city = read('ciudades/cordoba.json');
    final shared = read('prompts.json');
    final a = album({}, places: placesWithMap);
    final stops = [for (final p in a.pages) ...p.slots.map((s) => s.stop.id)];
    final cromos = {for (final c in city['cromos']! as List) (c as Map)['stop']: c['file']};
    expect(cromos.keys.toSet(), stops.toSet());
    final stickers = {
      for (final c in [...city['pegatinas']! as List, ...shared['pegatinas']! as List])
        (c as Map)['id'],
    };
    expect(stickers, {for (final s in a.stickers) s.id});
  });

  test('el código de cada ruta en los cromos no se repite en ninguna ciudad', () {
    final routeOf = <String, String>{};
    for (final f in Directory('../tools/album/ciudades').listSync().whereType<File>()) {
      final json = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
      for (final c in json['cromos']! as List) {
        final code = ((c as Map)['file'] as String).split('-').first;
        final route = '${f.uri.pathSegments.last}:${(c['stop'] as String).split('/').first}';
        expect(routeOf.putIfAbsent(code, () => route), route, reason: code);
      }
    }
  });

  test('album.json solo nombra paradas y pegatinas que existen', () {
    final json = jsonDecode(
      File('../content/cities/cordoba/album/album.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final a = album({}, places: placesWithMap);
    final stops = {for (final p in a.pages) ...p.slots.map((s) => s.stop.id)};
    for (final c in json['cromos']! as List) {
      expect(stops, contains((c as Map)['stop']));
    }
    final stickers = {for (final s in a.stickers) s.id};
    for (final c in json['stickers']! as List) {
      expect(stickers, contains((c as Map)['id']));
    }
  });
}

/// Las ilustraciones y acabados de verdad de Córdoba, de su `album.json`.
final realAlbumArt = AlbumArt.parse(
  jsonDecode(File('../content/cities/cordoba/album/album.json').readAsStringSync())
      as Map<String, Object?>,
  dir: 'assets/content/album',
  city: 'cordoba',
);
