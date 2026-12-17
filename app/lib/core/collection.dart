import 'content/catalog.dart';
import 'content/models.dart';
import 'routing/route_facts.dart';

/// Un nivel del pasaporte: se sube con los sellos de parada, de cualquier
/// ciudad. Nombres que no cambian con el género (docs/product/gamification.md).
class PassportLevel {
  const PassportLevel(this.rank, this.name, this.from, this.line);

  /// 0 el primero.
  final int rank;
  final String name;

  /// Sellos de parada para llegar.
  final int from;

  /// Una frase para el nivel.
  final String line;
}

/// Los seis niveles. Con Córdoba sola (68 sellos) se llega al último; con más
/// ciudades se podrán añadir niveles por encima.
const passportLevels = [
  PassportLevel(0, 'Oyente', 0, 'Escucha una parada entera y llega tu primer sello.'),
  PassportLevel(1, 'Paseante', 1, 'Ya tienes tu primer sello.'),
  PassportLevel(2, 'Caminante', 6, 'Ya conoces varios rincones.'),
  PassportLevel(3, 'Cronista', 15, 'Tienes historias para contar.'),
  PassportLevel(4, 'Guía', 30, 'Podrías enseñar la ciudad.'),
  PassportLevel(5, 'Leyenda', 50, 'Lo más alto del pasaporte.'),
];

/// El nivel que dan [stamps] sellos.
PassportLevel levelFor(int stamps) => passportLevels.lastWhere((l) => stamps >= l.from);

/// El sello de una ruta: se consigue al escuchar todas sus paradas no
/// opcionales. Mientras falte alguna, se ve en hueco con su avance.
class RouteSeal {
  RouteSeal({required this.entry, required this.content, required this.stamps, this.city})
    : progress = RouteProgress.of(content, stamps);

  final RouteEntry entry;
  final RouteContent content;
  final City? city;
  final Map<String, DateTime> stamps;
  final RouteProgress progress;

  bool get complete => progress.finished;

  /// Paradas que faltan para el sello.
  int get missing => progress.total - progress.heard;

  /// Cuándo se completó: el último sello de las paradas no opcionales.
  DateTime? get completedAt {
    if (!complete) return null;
    DateTime? last;
    for (final s in content.mainStops) {
      final at = stamps[s.id];
      if (at != null && (last == null || at.isAfter(last))) last = at;
    }
    return last;
  }

  /// Sellos de parada de la ruta, opcionales incluidas.
  int get stopStamps => content.stops.where((s) => stamps.containsKey(s.id)).length;
}

/// Una temática de la colección: se consigue con una ruta completa de ella.
class TopicBadge {
  const TopicBadge({required this.topic, required this.seals});

  final Topic topic;

  /// Las rutas de la temática que hay en la app.
  final List<RouteSeal> seals;

  bool get earned => seals.any((s) => s.complete);
  int get complete => seals.where((s) => s.complete).length;
}

/// Los sellos de una ciudad.
class CityCollection {
  const CityCollection({required this.city, required this.seals});

  final City city;
  final List<RouteSeal> seals;

  int get stamps => seals.fold(0, (n, s) => n + s.stopStamps);
  int get total => seals.fold(0, (n, s) => n + s.content.stops.length);
  int get complete => seals.where((s) => s.complete).length;
}

/// La colección del pasaporte. Sale entera de los sellos de parada guardados
/// en el móvil, sin datos aparte: niveles, sellos de ruta, temáticas y lo
/// que está más cerca de completarse.
class PassportCollection {
  PassportCollection._({required this.cities, required this.topics, required this.stamps});

  factory PassportCollection.of({
    required Catalog catalog,
    required Iterable<(RouteEntry, RouteContent)> routes,
    required Map<String, DateTime> stamps,
  }) {
    final byCity = <String, List<RouteSeal>>{};
    final seals = <RouteSeal>[];
    for (final (entry, content) in routes) {
      final city = catalog.cityOf(entry);
      final seal = RouteSeal(entry: entry, content: content, stamps: stamps, city: city);
      seals.add(seal);
      if (city != null) (byCity[city.id] ??= []).add(seal);
    }
    final known = {for (final s in seals) ...s.content.stops.map((stop) => stop.id)};
    return PassportCollection._(
      cities: [
        for (final c in catalog.activeCities)
          if (byCity[c.id] case final list?) CityCollection(city: c, seals: list),
      ],
      topics: [
        for (final t in catalog.topics)
          if (seals.where((s) => s.entry.topic.id == t.id).toList() case final list
              when list.isNotEmpty)
            TopicBadge(topic: t, seals: list),
      ],
      stamps: stamps.keys.where(known.contains).length,
    );
  }

  final List<CityCollection> cities;
  final List<TopicBadge> topics;

  /// Sellos de parada conseguidos (de paradas que la app conoce).
  final int stamps;

  List<RouteSeal> get seals => [for (final c in cities) ...c.seals];

  /// Sellos de parada que se pueden conseguir hoy en la app.
  int get total => cities.fold(0, (n, c) => n + c.total);

  int get completeRoutes => seals.where((s) => s.complete).length;
  int get earnedTopics => topics.where((t) => t.earned).length;

  PassportLevel get level => levelFor(stamps);

  /// El siguiente nivel, o null en el último.
  PassportLevel? get nextLevel =>
      level.rank + 1 < passportLevels.length ? passportLevels[level.rank + 1] : null;

  /// La ruta empezada a la que menos le falta para su sello; si empatan, la
  /// de sello más reciente.
  RouteSeal? get closest {
    final open = seals.where((s) => s.progress.inProgress).toList()
      ..sort((a, b) {
        final byMissing = a.missing.compareTo(b.missing);
        return byMissing != 0 ? byMissing : b.progress.last!.compareTo(a.progress.last!);
      });
    return open.firstOrNull;
  }
}

/// Lo que se consigue en un recorrido: las rutas que se completan y, si lo
/// hay, el nivel nuevo. Para celebrarlo en la pantalla final.
class PassportGain {
  const PassportGain({required this.completed, required this.level, required this.closest});

  /// Compara la colección de antes del recorrido con la de después.
  factory PassportGain.between(PassportCollection before, PassportCollection after) {
    final had = {
      for (final s in before.seals)
        if (s.complete) s.entry.id,
    };
    return PassportGain(
      completed: [
        for (final s in after.seals)
          if (s.complete && !had.contains(s.entry.id)) s,
      ],
      level: after.level.rank > before.level.rank ? after.level : null,
      closest: after.closest,
    );
  }

  /// Sellos de ruta conseguidos en este recorrido.
  final List<RouteSeal> completed;

  /// El nivel al que se ha subido, si se ha subido.
  final PassportLevel? level;

  /// Lo que queda más cerca, para animar a seguir.
  final RouteSeal? closest;

  bool get isEmpty => completed.isEmpty && level == null;
}
