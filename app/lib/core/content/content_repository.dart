import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../maps/city_map.dart';
import 'album_art.dart';
import 'catalog.dart';
import 'models.dart';
import 'places.dart';
import 'photos.dart';
import 'recordings.dart';
import 'script_parser.dart';

/// Carga el catálogo, las rutas y sus grabaciones desde los recursos de la
/// app, copiados de content/ con `dart run tool/sync_content.dart`.
///
/// La copia aplana las carpetas: el guion `content/cities/<ciudad>/<ruta>/X.md`
/// queda en `assets/content/routes/<ruta>--X.md`, y sus audios en
/// `assets/content/audio/<ruta>--X`.
class ContentRepository {
  ContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  static const routesDir = 'assets/content/routes';
  static const audioDir = 'assets/content/audio';
  static const photosDir = 'assets/content/photos';
  static const albumDir = 'assets/content/album';

  Future<Map<String, Object?>> _json(String path) async =>
      jsonDecode(await _bundle.loadString(path)) as Map<String, Object?>;

  /// Temáticas, ciudades y rutas. Solo se leen las ciudades activas.
  Future<Catalog> loadCatalog() async {
    final index = await _json('assets/content/catalog.json');
    final cities = <String, Map<String, Object?>>{};
    for (final c in index['cities'] as List) {
      final city = c as Map<String, Object?>;
      if (city['status'] != CityStatus.active.key) continue;
      final id = city['id'] as String;
      cities[id] = await _json('assets/content/cities/$id.json');
    }
    return Catalog.parse(index, (id) => cities[id]!);
  }

  /// Dónde está cada parada, para las rutas a medida. Sin archivo, nada.
  Future<StopPlaces> loadPlaces(Catalog catalog) async {
    var places = StopPlaces.empty;
    for (final city in catalog.activeCities) {
      StopPlaces cityPlaces;
      try {
        cityPlaces = StopPlaces.parse(await _json('assets/content/cities/${city.id}-places.json'));
      } on Object {
        // Ciudad sin coordenadas: no entra en las rutas a medida.
        continue;
      }
      try {
        final text = await _bundle.loadString('assets/content/cities/${city.id}-map.json');
        // Un mega de JSON: se lee fuera del hilo de la pantalla.
        final map = await Isolate.run(
          () => CityMap.parse(jsonDecode(text) as Map<String, Object?>),
        );
        cityPlaces = cityPlaces.withMap(map);
      } on Object {
        // Sin mapa de calles: plano esquemático y distancias estimadas.
      }
      places = places.merge(cityPlaces);
    }
    return places;
  }

  /// Fotos con su autoría y licencia.
  Future<PhotoIndex> loadPhotos() async {
    try {
      return PhotoIndex.parse(await _json('$photosDir/photos.json'), dir: photosDir);
    } on Object {
      return PhotoIndex.empty;
    }
  }

  /// Ilustraciones de los cromos y pegatinas de cada ciudad. Sin archivo, el
  /// álbum dibuja los cromos con el motivo de cada sello.
  Future<AlbumArt> loadAlbumArt(Catalog catalog) async {
    var art = AlbumArt.empty;
    for (final city in catalog.activeCities) {
      final String text;
      try {
        text = await _bundle.loadString('$albumDir/${city.id}.json');
      } on Object {
        continue; // La ciudad aún no tiene ilustraciones.
      }
      final json = jsonDecode(text) as Map<String, Object?>;
      art = art.merge(AlbumArt.parse(json, dir: albumDir, city: city.id));
    }
    return art;
  }

  /// Guiones de una ruta que se puede recorrer.
  Future<RouteContent> loadRoute(RouteEntry entry) async {
    final key = entry.scripts!;
    final index = await _json('$routesDir/index.json');
    final files = (index[key] as List?)?.cast<String>();
    if (files == null) throw FormatException('No están los guiones de $key');
    return buildRoute(
      key: key,
      files: {for (final f in files) f: await _bundle.loadString('$routesDir/$key--$f')},
    );
  }

  /// Grabaciones de la ruta que van dentro de la app y siguen coincidiendo
  /// con los guiones. Sin manifiesto, ninguna.
  Future<Recordings> loadRecordings(RouteContent route) async {
    final String manifest;
    try {
      manifest = await _bundle.loadString('$audioDir/${route.key}--manifest.json');
    } on Object {
      return Recordings.empty;
    }
    final assets = (await AssetManifest.loadFromAssetBundle(_bundle)).listAssets();
    return Recordings.fromManifest(
      jsonDecode(manifest) as Map<String, Object?>,
      route,
      asset: (file) => '$audioDir/${route.key}--$file',
      available: assets.toSet(),
    );
  }

  /// Construye la ruta a partir de sus archivos (también en pruebas):
  /// `README.md`, la presentación `00-…`, las paradas `NN-…` y el cierre,
  /// el archivo cuyo nombre contiene «cierre».
  static RouteContent buildRoute({
    required String key,
    required Map<String, String> files,
    ScriptParser parser = const ScriptParser(),
  }) {
    String? readme;
    MapEntry<String, String>? intro;
    MapEntry<String, String>? closing;
    final stops = <MapEntry<String, String>>[];
    for (final e in files.entries) {
      final name = e.key.replaceAll(RegExp(r'\.md$'), '');
      if (e.key == 'README.md') {
        readme = e.value;
      } else if (name.contains('cierre')) {
        closing = MapEntry(name, e.value);
      } else if (name.startsWith('00-')) {
        intro = MapEntry(name, e.value);
      } else if (RegExp(r'^\d\d-').hasMatch(name)) {
        stops.add(MapEntry(name, e.value));
      }
    }
    if (readme == null || intro == null || closing == null || stops.isEmpty) {
      throw FormatException(
        'A la ruta $key le falta el README, la presentación, el cierre o las paradas',
      );
    }
    stops.sort((a, b) => a.key.compareTo(b.key));
    final closingStop = parser.parseStop('$key/${closing.key}', closing.value);
    final segments = closingStop.segments;
    // Un cierre con dos versiones trae la corta rotulada «sin …». Lo demás
    // es el cierre entero, aunque sean varios apartados (el de «Manos»).
    final short = segments.where((s) => s.label.toLowerCase().contains('sin ')).firstOrNull;
    final full = _joined([
      for (final s in segments)
        if (s != short) s,
    ]);
    return RouteContent(
      key: key,
      title: parser.parseRouteTitle(readme),
      intro: parser.parseStop('$key/${intro.key}', intro.value),
      stops: [for (final e in stops) parser.parseStop('$key/${e.key}', e.value)],
      closingFull: full,
      closingShort: short ?? full,
      closingFile: closing.key,
      sources: parser.parseSources(readme),
    );
  }
}

/// Varios apartados seguidos como uno solo: sus párrafos en orden y sus
/// naturalezas.
Segment _joined(List<Segment> parts) => parts.length == 1
    ? parts.first
    : Segment(
        id: parts.first.id,
        label: parts.map((s) => s.label).join(' + '),
        natures: {for (final s in parts) ...s.natures}.toList(),
        paragraphs: [for (final s in parts) ...s.paragraphs],
        speakers: parts.every((s) => s.speakers.isEmpty)
            ? const []
            : [
                for (final s in parts)
                  for (var i = 0; i < s.paragraphs.length; i++) s.speakerOf(i),
              ],
      );
