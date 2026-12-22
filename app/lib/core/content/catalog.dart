/// Catálogo de ciudades, temáticas y rutas (content/catalog.json y
/// `content/cities/<ciudad>/city.json`).
///
/// Las temáticas son comunes a todas las ciudades; cada ciudad aporta sus
/// rutas. Nada de una ciudad concreta está en el código.
library;

import 'package:trigger_engine/trigger_engine.dart';

/// Temática común a todas las ciudades (Misterio, Capas…).
class Topic {
  const Topic({required this.id, required this.name, required this.pitch, required this.color});

  final String id;
  final String name;
  final String pitch;

  /// Nombre del color de la paleta (lila, amarillo…).
  final String color;
}

enum CityStatus {
  /// Tiene rutas en la app.
  active('activa'),

  /// Candidata, sin contenido todavía.
  proposed('propuesta');

  const CityStatus(this.key);
  final String key;
}

/// Ciudad del índice del catálogo.
class CityRef {
  const CityRef({
    required this.id,
    required this.name,
    required this.region,
    required this.status,
    this.center,
  });

  final String id;
  final String name;
  final String region;
  final CityStatus status;

  /// Centro de la ciudad, para elegir la más cercana a quien usa la app.
  final GeoPoint? center;
}

enum RouteStatus {
  available('disponible', 'Disponible'),
  preparing('en-preparacion', 'En preparación'),
  research('investigacion', 'En investigación'),
  idea('idea', 'Idea');

  const RouteStatus(this.key, this.label);
  final String key;
  final String label;
}

/// Estado de verificación de un lugar (docs/content/cordoba-research.md, §1).
enum PlaceCheck {
  checked('contrastado', 'Contrastado'),
  pending('pendiente', 'Por comprobar'),
  unknown('por-investigar', 'Por investigar');

  const PlaceCheck(this.key, this.label);
  final String key;
  final String label;
}

class CandidatePlace {
  const CandidatePlace({required this.name, required this.check, this.note});

  final String name;
  final PlaceCheck check;
  final String? note;
}

/// Una ruta del catálogo: jugable si tiene guiones, si no, una ficha de lo
/// que se está preparando.
class RouteEntry {
  const RouteEntry({
    required this.id,
    required this.title,
    required this.topic,
    required this.status,
    required this.pitch,
    required this.places,
    this.scripts,
    this.minutes,
    this.sensitive,
    this.cover,
  });

  final String id;
  final String title;
  final Topic topic;
  final RouteStatus status;
  final String pitch;
  final List<CandidatePlace> places;

  /// Carpeta de los guiones, si la ruta se puede recorrer.
  final String? scripts;

  /// Duración tal como la da la investigación (puede ser estimada).
  final String? minutes;

  /// Aviso de temas delicados.
  final String? sensitive;

  /// Foto de portada (id de content/photos/photos.json).
  final String? cover;

  bool get playable => status == RouteStatus.available && scripts != null;
}

class City {
  const City({required this.ref, required this.tagline, required this.routes});

  final CityRef ref;
  final String tagline;
  final List<RouteEntry> routes;

  String get id => ref.id;
  String get name => ref.name;

  List<RouteEntry> routesOf(Topic topic) => [
    for (final r in routes)
      if (r.topic.id == topic.id) r,
  ];
}

class Catalog {
  const Catalog({required this.topics, required this.cities, required this.loaded});

  final List<Topic> topics;
  final List<CityRef> cities;

  /// Ciudades activas con sus rutas, por id.
  final Map<String, City> loaded;

  static const empty = Catalog(topics: [], cities: [], loaded: {});

  Topic topic(String id) => topics.firstWhere((t) => t.id == id);

  List<City> get activeCities => [for (final c in cities) ?loaded[c.id]];

  /// Rutas que se pueden recorrer, de todas las ciudades activas.
  List<RouteEntry> get playable => [
    for (final c in activeCities)
      for (final r in c.routes)
        if (r.playable) r,
  ];

  /// Ciudad a la que pertenece una ruta.
  City? cityOf(RouteEntry entry) {
    for (final c in activeCities) {
      if (c.routes.any((r) => r.id == entry.id)) return c;
    }
    return null;
  }

  RouteEntry? entry(String id) {
    for (final c in activeCities) {
      for (final r in c.routes) {
        if (r.id == id) return r;
      }
    }
    return null;
  }

  List<CityRef> get upcoming => [
    for (final c in cities)
      if (c.status == CityStatus.proposed) c,
  ];

  /// Lee el índice. [cityJson] devuelve el city.json de una ciudad activa.
  static Catalog parse(
    Map<String, Object?> index,
    Map<String, Object?> Function(String cityId) cityJson,
  ) {
    final topics = [
      for (final raw in index['themes'] as List)
        if (raw case final Map<String, Object?> t)
          Topic(
            id: t['id'] as String,
            name: t['name'] as String,
            pitch: t['pitch'] as String,
            color: t['color'] as String,
          ),
    ];
    final byId = {for (final t in topics) t.id: t};
    final refs = [
      for (final raw in index['cities'] as List)
        if (raw case final Map<String, Object?> c)
          CityRef(
            id: c['id'] as String,
            name: c['name'] as String,
            region: c['region'] as String,
            status: _enum(CityStatus.values, c['status'], (s) => s.key, 'estado de ciudad'),
            center: switch (c['center']) {
              {'lat': final num lat, 'lon': final num lon} => GeoPoint(
                lat.toDouble(),
                lon.toDouble(),
              ),
              _ => null,
            },
          ),
    ];
    final loaded = <String, City>{};
    final scripts = <String>{};
    for (final ref in refs) {
      if (ref.status != CityStatus.active) continue;
      final json = cityJson(ref.id);
      final seen = <String>{};
      final routes = <RouteEntry>[];
      for (final raw in json['routes'] as List) {
        final r = raw as Map<String, Object?>;
        final id = r['id'] as String;
        if (!seen.add(id)) throw FormatException('Ruta repetida: $id');
        final topic = byId[r['theme']];
        if (topic == null) {
          throw FormatException('La ruta $id usa una temática que no existe: ${r['theme']}');
        }
        final entry = RouteEntry(
          id: id,
          title: r['title'] as String,
          topic: topic,
          status: _enum(RouteStatus.values, r['status'], (s) => s.key, 'estado de $id'),
          pitch: r['pitch'] as String,
          scripts: r['scripts'] as String?,
          minutes: r['minutes'] as String?,
          sensitive: r['sensitive'] as String?,
          cover: r['cover'] as String?,
          places: [
            for (final p in r['places'] as List)
              if (p case final Map<String, Object?> place)
                CandidatePlace(
                  name: place['name'] as String,
                  check: _enum(
                    PlaceCheck.values,
                    place['check'],
                    (c) => c.key,
                    'verificación en $id',
                  ),
                  note: place['note'] as String?,
                ),
          ],
        );
        if (entry.status == RouteStatus.available && entry.scripts == null) {
          throw FormatException('La ruta $id está disponible pero no tiene guiones');
        }
        if (entry.scripts != null && !scripts.add(entry.scripts!)) {
          throw FormatException('Dos rutas usan los mismos guiones: ${entry.scripts}');
        }
        routes.add(entry);
      }
      loaded[ref.id] = City(ref: ref, tagline: json['tagline'] as String, routes: routes);
    }
    return Catalog(topics: topics, cities: refs, loaded: loaded);
  }

  static T _enum<T>(List<T> values, Object? key, String Function(T) keyOf, String what) =>
      values.firstWhere(
        (v) => keyOf(v) == key,
        orElse: () => throw FormatException('Valor desconocido para $what: $key'),
      );
}

/// La ciudad que toca según dónde está el móvil. Se calcula en el propio
/// móvil con el centro de cada ciudad del catálogo; no se consulta ningún
/// servicio.
class CityGuess {
  const CityGuess({required this.city, required this.km, this.upcoming});

  /// A menos de esta distancia del centro, se está en la ciudad.
  static const nearKm = 30.0;

  /// La ciudad con rutas más cercana y a cuántos km en línea recta.
  final City city;
  final double km;

  /// La ciudad del catálogo en la que se está, si aún no tiene rutas.
  final CityRef? upcoming;

  /// Se está en [city] o en sus alrededores.
  bool get inCity => km <= nearKm;

  /// Distancia redondeada para decirla («a unos 130 km»).
  int get roundedKm => km < 100 ? (km / 5).round() * 5 : (km / 10).round() * 10;

  /// Null si ninguna ciudad con rutas tiene centro.
  static CityGuess? of(Catalog catalog, GeoPoint at) {
    City? best;
    var bestKm = double.infinity;
    for (final c in catalog.activeCities) {
      final center = c.ref.center;
      if (center == null) continue;
      final km = center.distanceTo(at) / 1000;
      if (km < bestKm) (best, bestKm) = (c, km);
    }
    if (best == null) return null;
    CityRef? upcoming;
    var upcomingKm = nearKm;
    for (final c in catalog.cities) {
      final center = c.center;
      if (c.status == CityStatus.active || center == null) continue;
      final km = center.distanceTo(at) / 1000;
      if (km <= upcomingKm && km < bestKm) (upcoming, upcomingKm) = (c, km);
    }
    return CityGuess(city: best, km: bestKm, upcoming: upcoming);
  }
}
