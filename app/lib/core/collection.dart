import 'dart:math' as math;

import 'content/catalog.dart';
import 'content/models.dart';
import 'routing/route_facts.dart';

/// Un nivel del pasaporte. Cada ciudad tiene los suyos y se miden con la
/// parte de sus rutas que se ha escuchado, no con números fijos: cuando
/// llegan rutas o ciudades nuevas, lo que hace falta se ajusta solo.
/// Nombres que no cambian con el género (docs/product/gamification.md).
class PassportLevel {
  const PassportLevel(this.rank, this.name, this.share, this.line, this.rule);

  /// 0 el primero.
  final int rank;
  final String name;

  /// Parte de las paradas de la ciudad (sin las opcionales) que hace falta.
  /// El segundo nivel llega con la primera parada.
  final double share;

  /// Una frase para el nivel.
  final String line;

  /// Lo que pide, en palabras («un cuarto de las paradas»).
  final String rule;
}

/// Los seis niveles de cada ciudad. El último pide todas sus rutas con sello.
const passportLevels = [
  PassportLevel(
    0,
    'Oyente',
    0,
    'Escucha una parada entera y llega tu primer cromo.',
    'para empezar',
  ),
  PassportLevel(1, 'Paseante', 0, 'Ya tienes tu primer cromo.', 'la primera parada'),
  PassportLevel(2, 'Caminante', 0.10, 'Ya conoces varios rincones.', 'el 10 % de las paradas'),
  PassportLevel(3, 'Cronista', 0.25, 'Tienes historias para contar.', 'un cuarto de las paradas'),
  PassportLevel(4, 'Guía', 0.50, 'Podrías enseñar la ciudad.', 'la mitad de las paradas'),
  PassportLevel(5, 'Leyenda', 1, 'Conoces cada rincón de sus rutas.', 'todas las rutas'),
];

/// Paradas que pide cada nivel en una ciudad de [total] paradas (sin las
/// opcionales). Cada nivel pide al menos una más que el anterior, y el
/// último, todas.
List<int> levelSteps(int total) {
  final steps = <int>[0];
  for (final l in passportLevels.skip(1)) {
    final want = l.rank == 1 ? 1 : (l.share * total).ceil();
    steps.add(math.min(total, math.max(steps.last + 1, want)));
  }
  return steps;
}

/// Niveles de la versión 0.14, por sellos de cualquier parada. Solo para no
/// bajar de nivel a quien ya lo tenía al actualizar.
int legacyRank(int stamps) => [0, 1, 6, 15, 30, 50].lastIndexWhere((from) => stamps >= from);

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

/// La página de una ciudad: sus sellos de ruta y su nivel.
class CityCollection {
  CityCollection({required this.city, required this.seals, this.held = 0})
    : heard = seals.fold(0, (n, s) => n + s.progress.heard),
      mainTotal = seals.fold(0, (n, s) => n + s.progress.total);

  final City city;
  final List<RouteSeal> seals;

  /// El nivel más alto que se tuvo en esta ciudad: no se pierde aunque
  /// lleguen rutas nuevas.
  final int held;

  /// Paradas (sin las opcionales) escuchadas y cuántas hay: lo que cuenta
  /// para el nivel.
  final int heard;
  final int mainTotal;

  /// Sellos de parada, opcionales incluidas, y cuántos hay.
  int get stamps => seals.fold(0, (n, s) => n + s.stopStamps);
  int get total => seals.fold(0, (n, s) => n + s.content.stops.length);
  int get complete => seals.where((s) => s.complete).length;

  /// Rutas sin sello todavía.
  int get open => seals.length - complete;

  /// Paradas que pide cada nivel con las rutas de hoy.
  List<int> get steps => levelSteps(mainTotal);

  /// El nivel que dan los sellos de hoy.
  int get earned => steps.lastIndexWhere((n) => heard >= n);

  PassportLevel get level => passportLevels[math.max(held, earned)];

  /// El siguiente nivel, o null en el último.
  PassportLevel? get nextLevel =>
      level.rank + 1 < passportLevels.length ? passportLevels[level.rank + 1] : null;

  /// Paradas que faltan para el siguiente nivel.
  int get toNext => switch (nextLevel) {
    final next? => math.max(0, steps[next.rank] - heard),
    null => 0,
  };

  /// Desde dónde se cuenta la barra del nivel: lo que pidió el nivel, o lo
  /// escuchado si el nivel se consiguió con menos rutas que ahora.
  int get levelFloor => math.min(steps[level.rank], heard);
}

/// La colección del pasaporte. Sale entera de los sellos de parada guardados
/// en el móvil, sin datos aparte: niveles, sellos de ruta, temáticas y lo
/// que está más cerca de completarse.
class PassportCollection {
  PassportCollection._({required this.cities, required this.topics, required this.stamps});

  /// [held]: el nivel más alto guardado de cada ciudad, por id.
  factory PassportCollection.of({
    required Catalog catalog,
    required Iterable<(RouteEntry, RouteContent)> routes,
    required Map<String, DateTime> stamps,
    Map<String, int> held = const {},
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
          if (byCity[c.id] case final list?)
            CityCollection(
              city: c,
              seals: list,
              held: math.min(held[c.id] ?? 0, passportLevels.length - 1),
            ),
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

  /// La página de una ciudad, si tiene rutas que se pueden recorrer.
  CityCollection? cityOf(String id) => cities.where((c) => c.city.id == id).firstOrNull;

  /// Ciudades con algún sello.
  int get visitedCities => cities.where((c) => c.stamps > 0).length;

  /// El nivel de cada ciudad, para guardarlo.
  Map<String, int> get ranks => {for (final c in cities) c.city.id: c.level.rank};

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
/// hay, el nivel nuevo en su ciudad. Para celebrarlo en la pantalla final.
class PassportGain {
  const PassportGain({required this.completed, required this.level, required this.closest});

  /// Compara la colección de antes del recorrido con la de después.
  factory PassportGain.between(PassportCollection before, PassportCollection after) {
    final had = {
      for (final s in before.seals)
        if (s.complete) s.entry.id,
    };
    CityCollection? up;
    for (final c in after.cities) {
      final was = before.cityOf(c.city.id)?.level.rank ?? 0;
      if (c.level.rank > was) {
        up = c;
        break;
      }
    }
    return PassportGain(
      completed: [
        for (final s in after.seals)
          if (s.complete && !had.contains(s.entry.id)) s,
      ],
      level: up,
      closest: after.closest,
    );
  }

  /// Sellos de ruta conseguidos en este recorrido.
  final List<RouteSeal> completed;

  /// La ciudad en la que se ha subido de nivel, si se ha subido.
  final CityCollection? level;

  /// Lo que queda más cerca, para animar a seguir.
  final RouteSeal? closest;

  bool get isEmpty => completed.isEmpty && level == null;
}
