import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/catalog.dart';
import 'package:ruta_app/core/content/photos.dart';

import 'content_test.dart' show loadRealRoute;

/// Catálogo real de content/, como lo lee la app.
Catalog loadRealCatalog() {
  Map<String, Object?> read(String path) =>
      jsonDecode(File('../content/$path').readAsStringSync()) as Map<String, Object?>;
  return Catalog.parse(read('catalog.json'), (id) => read('cities/$id/city.json'));
}

void main() {
  final catalog = loadRealCatalog();

  test('Córdoba es la única ciudad activa', () {
    expect(catalog.activeCities.map((c) => c.id), ['cordoba']);
    expect(catalog.upcoming, isNotEmpty);
    expect(catalog.upcoming.every((c) => !catalog.loaded.containsKey(c.id)), isTrue);
  });

  test('Misterio tiene varias rutas', () {
    final cordoba = catalog.loaded['cordoba']!;
    expect(cordoba.routesOf(catalog.topic('misterio')).length, greaterThanOrEqualTo(5));
  });

  test('cada ruta que se puede recorrer tiene sus guiones y el mismo título', () {
    final playable = catalog.playable;
    expect(playable.map((r) => r.scripts), contains('pilot-r1'));
    for (final r in playable) {
      expect(loadRealRoute(r.scripts!).title, r.title, reason: r.id);
    }
  });

  test('cada portada es una foto con licencia libre, autor y archivo', () {
    final json = jsonDecode(File('../content/photos/photos.json').readAsStringSync());
    final photos = PhotoIndex.parse(json as Map<String, Object?>, dir: '../content/photos');
    for (final p in photos.byId.values) {
      expect(File(p.asset).existsSync(), isTrue, reason: p.asset);
      expect(p.author.trim(), isNotEmpty, reason: p.id);
      expect(p.source, startsWith('https://commons.wikimedia.org/wiki/File:'), reason: p.id);
    }
    for (final r in catalog.loaded['cordoba']!.routes) {
      expect(photos[r.cover], isNotNull, reason: 'portada de ${r.id}');
    }
  });

  test('cada ruta tiene lugares y cada temática se usa', () {
    final routes = catalog.loaded['cordoba']!.routes;
    expect(routes.every((r) => r.places.isNotEmpty), isTrue);
    for (final t in catalog.topics) {
      expect(routes.any((r) => r.topic.id == t.id), isTrue, reason: t.id);
    }
  });

  test('Granada, aún propuesta, tiene un city.json que la app aceptaría', () {
    Map<String, Object?> read(String path) =>
        jsonDecode(File('../content/$path').readAsStringSync()) as Map<String, Object?>;
    final index = read('catalog.json');
    final cities = [
      for (final c in index['cities'] as List)
        if (c case {'id': 'granada'}) {...c as Map<String, Object?>, 'status': 'activa'} else c,
    ];
    final asActive = Catalog.parse({
      ...index,
      'cities': cities,
    }, (id) => read('cities/$id/city.json'));
    final granada = asActive.loaded['granada']!;
    expect(granada.routes, hasLength(20));
    expect(granada.routes.every((r) => r.places.isNotEmpty), isTrue);
    for (final t in asActive.topics) {
      expect(granada.routes.any((r) => r.topic.id == t.id), isTrue, reason: t.id);
    }
    // Las portadas que ya tiene son fotos de photos.json.
    final photos = PhotoIndex.parse(read('photos/photos.json'), dir: '../content/photos');
    for (final r in granada.routes.where((r) => r.cover != null)) {
      expect(photos[r.cover], isNotNull, reason: 'portada de ${r.id}');
    }
    // Hasta que se pueda recorrer una ruta, Granada no se activa.
    expect(granada.routes.where((r) => r.playable), isEmpty);
  });

  group('errores de formato', () {
    Map<String, Object?> index() => {
      'themes': [
        {'id': 'misterio', 'name': 'Misterio', 'pitch': '', 'color': 'lila'},
      ],
      'cities': [
        {'id': 'x', 'name': 'X', 'region': 'R', 'status': 'activa'},
      ],
    };
    Map<String, Object?> route(String id, {String theme = 'misterio', String status = 'idea'}) => {
      'id': id,
      'title': id,
      'theme': theme,
      'status': status,
      'pitch': '',
      'places': <Object?>[],
    };
    Catalog parse(List<Map<String, Object?>> routes) =>
        Catalog.parse(index(), (_) => {'tagline': '', 'routes': routes});

    test('ruta repetida', () {
      expect(() => parse([route('a'), route('a')]), throwsFormatException);
    });

    test('temática que no existe', () {
      expect(() => parse([route('a', theme: 'otra')]), throwsFormatException);
    });

    test('estado desconocido', () {
      expect(() => parse([route('a', status: 'lista')]), throwsFormatException);
    });

    test('disponible sin guiones', () {
      expect(() => parse([route('a', status: 'disponible')]), throwsFormatException);
    });
  });
}
