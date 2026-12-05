import 'dart:convert';

import 'package:flutter/services.dart';

import 'catalog.dart';
import 'models.dart';
import 'recordings.dart';
import 'script_parser.dart';

/// Carga la ruta del piloto desde los recursos de la app.
///
/// Los archivos son una copia de content/cities/cordoba/pilot-r1, hecha con
/// `dart run tool/sync_content.dart`.
class ContentRepository {
  ContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  static const _base = 'assets/content/cordoba/r1';
  static const audioDir = '$_base/audio';

  static const stopFiles = [
    '01-torre-de-la-malmuerta',
    '02-plaza-de-capuchinos',
    '03-cuesta-del-bailio',
    '04-plaza-del-potro',
  ];

  /// Temáticas, ciudades y rutas. Solo se leen las ciudades activas.
  Future<Catalog> loadCatalog() async {
    Future<Map<String, Object?>> json(String path) async =>
        jsonDecode(await _bundle.loadString(path)) as Map<String, Object?>;
    final index = await json('assets/content/catalog.json');
    final cities = <String, Map<String, Object?>>{};
    for (final c in index['cities'] as List) {
      final city = c as Map<String, Object?>;
      if (city['status'] != CityStatus.active.key) continue;
      final id = city['id'] as String;
      cities[id] = await json('assets/content/cities/$id.json');
    }
    return Catalog.parse(index, (id) => cities[id]!);
  }

  Future<RouteContent> loadPilotRoute() async {
    const parser = ScriptParser();
    Future<String> read(String name) => _bundle.loadString('$_base/$name.md');
    return buildRoute(
      parser: parser,
      readme: await read('README'),
      intro: await read('00-presentacion'),
      stops: {for (final f in stopFiles) f: await read(f)},
      closing: await read('05-cierre'),
    );
  }

  /// Grabaciones de la ruta que van dentro de la app y siguen coincidiendo
  /// con los guiones. Sin manifiesto, ninguna.
  Future<Recordings> loadRecordings(RouteContent route) async {
    final String manifest;
    try {
      manifest = await _bundle.loadString('$audioDir/manifest.json');
    } on Object {
      return Recordings.empty;
    }
    final assets = (await AssetManifest.loadFromAssetBundle(_bundle)).listAssets();
    return Recordings.fromManifest(
      jsonDecode(manifest) as Map<String, Object?>,
      route,
      assetDir: audioDir,
      available: assets.toSet(),
    );
  }

  /// Construye la ruta a partir del texto de los archivos (también en pruebas).
  static RouteContent buildRoute({
    required ScriptParser parser,
    required String readme,
    required String intro,
    required Map<String, String> stops,
    required String closing,
  }) {
    final closingStop = parser.parseStop('05-cierre', closing);
    final full = closingStop.segments.firstWhere(
      (s) => !s.label.contains('sin la plaza'),
    );
    final short = closingStop.segments.firstWhere(
      (s) => s.label.contains('sin la plaza'),
    );
    return RouteContent(
      title: parser.parseRouteTitle(readme),
      intro: parser.parseStop('00-presentacion', intro),
      stops: [for (final e in stops.entries) parser.parseStop(e.key, e.value)],
      closingFull: full,
      closingShort: short,
      sources: parser.parseSources(readme),
    );
  }
}
