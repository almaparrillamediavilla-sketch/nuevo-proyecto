import 'dart:math' as math;

import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../content/models.dart';
import '../content/places.dart';

/// Ritmo al caminar.
enum Pace {
  calm('Tranquilo', 3.5),
  normal('Normal', 4.3),
  brisk('Ligero', 5.0);

  const Pace(this.label, this.kmh);
  final String label;
  final double kmh;

  double get metersPerMinute => kmh * 1000 / 60;
}

/// Una historia que el motor puede usar como capítulo: una ruta de autor
/// entera, con su presentación, sus paradas y su cierre.
class Candidate {
  const Candidate({
    required this.content,
    required this.title,
    required this.topicId,
    required this.topicName,
    required this.paragraphTime,
  });

  final RouteContent content;
  final String title;
  final String topicId;
  final String topicName;

  /// Lo que dura un párrafo al oírlo (grabado o leído por el móvil).
  final Duration Function(String paragraph) paragraphTime;

  String get key => content.key;

  Duration timeOf(Iterable<Segment> segments) {
    var d = Duration.zero;
    for (final s in segments) {
      for (final p in s.paragraphs) {
        d += paragraphTime(p);
      }
    }
    return d;
  }

  StopContent? get optionalStop => content.stops.where((s) => s.optional).firstOrNull;
}

/// Una historia dentro de la ruta a medida.
class Chapter {
  const Chapter(this.source, {this.withOptional = false});

  final Candidate source;
  final bool withOptional;

  List<StopContent> get stops => withOptional ? source.content.stops : source.content.mainStops;
  Segment get closing => withOptional ? source.content.closingFull : source.content.closingShort;

  Duration get listen =>
      source.timeOf(source.content.intro.segments) +
      source.timeOf([for (final s in stops) ...s.segments]) +
      source.timeOf([closing]);

  Chapter copyWith({bool? withOptional}) =>
      Chapter(source, withOptional: withOptional ?? this.withOptional);
}

/// Lo que pide la persona.
class RouteRequest {
  const RouteRequest({
    this.topics = const {},
    this.minutes = 60,
    this.start,
    this.startLabel,
    this.pace = Pace.normal,
    this.avoid = const {},
    this.must = const [],
  });

  /// Temáticas elegidas; vacío es «sorpréndeme».
  final Set<String> topics;
  final int minutes;
  final GeoPoint? start;

  /// Cómo nombrar el punto de partida en la explicación («ti», «la Mezquita»).
  final String? startLabel;
  final Pace pace;

  /// Historias que no se quieren (claves de ruta).
  final Set<String> avoid;

  /// Historias que se quieren sí o sí, en este orden de preferencia.
  final List<String> must;

  bool get surprise => topics.isEmpty;

  RouteRequest copyWith({int? minutes, Pace? pace, Set<String>? avoid, List<String>? must}) =>
      RouteRequest(
        topics: topics,
        minutes: minutes ?? this.minutes,
        start: start,
        startLabel: startLabel,
        pace: pace ?? this.pace,
        avoid: avoid ?? this.avoid,
        must: must ?? this.must,
      );
}

/// La ruta propuesta y por qué es así.
class Proposal {
  const Proposal({
    required this.request,
    required this.chapters,
    required this.listen,
    required this.look,
    required this.walk,
    required this.meters,
    required this.startMeters,
    required this.notes,
    required this.others,
  });

  final RouteRequest request;
  final List<Chapter> chapters;
  final Duration listen;

  /// Un rato en cada parada para mirar.
  final Duration look;
  final Duration walk;

  /// Metros a pie estimados, sin contar el camino hasta la primera parada.
  final double meters;

  /// Del punto de partida a la primera parada, si se conoce.
  final double? startMeters;

  /// Explicación de la selección, frase a frase.
  final List<String> notes;

  /// Historias que se pueden añadir.
  final List<Candidate> others;

  Duration get total => listen + look + walk;
  int get stopCount => chapters.fold(0, (n, c) => n + c.stops.length);
  bool get isEmpty => chapters.isEmpty;
}

/// Motor de rutas a medida, sin IA y sin conexión (architecture.md §5).
///
/// Compone la ruta con historias enteras de la biblioteca: cada una suena
/// con su presentación y su cierre, porque las paradas se escribieron para
/// oírse en orden y muchas citan a la anterior. Elige cuáles y en qué orden
/// para que quepan en el tiempo pedido, con poco camino entre ellas, y
/// prefiere las que aún no se han escuchado.
class RouteBuilder {
  RouteBuilder({required List<Candidate> candidates, required this.places, this.heard = const {}})
    : candidates = [
        for (final c in candidates)
          if (c.content.stops.every((s) => places.of(s.id) != null)) c,
      ] {
    _center = _median([for (final c in this.candidates) ...c.content.stops.map(_at)]);
  }

  final List<Candidate> candidates;
  final StopPlaces places;

  /// Paradas ya escuchadas (sellos del pasaporte).
  final Set<String> heard;

  /// Sin mapa de la ciudad, las distancias en línea recta se alargan este
  /// tanto por las calles.
  static const detour = 1.35;

  /// Minutos para mirar en cada parada.
  static const lookMinutes = 1;

  /// Más lejos del centro que esto, una historia no se encadena andando.
  static const walkableRadius = 3500.0;

  /// Margen sobre el tiempo pedido.
  static const slack = Duration(minutes: 5);

  late final GeoPoint _center;

  /// Temáticas que «sorpréndeme» deja fuera: las misiones son para ir con
  /// peques y las de temporada tienen su momento.
  static const notInSurprise = {'en-familia', 'temporada'};

  GeoPoint _at(StopContent s) => places.of(s.id)!;

  static GeoPoint _median(List<GeoPoint> ps) {
    if (ps.isEmpty) return const GeoPoint(0, 0);
    final lat = [for (final p in ps) p.latitude]..sort();
    final lon = [for (final p in ps) p.longitude]..sort();
    return GeoPoint(lat[lat.length ~/ 2], lon[lon.length ~/ 2]);
  }

  bool walkable(Candidate c) =>
      c.content.stops.every((s) => _at(s).distanceTo(_center) <= walkableRadius);

  double _walkMeters(StopContent a, StopContent b) => walkingBetween(places, a.id, b.id);

  /// Metros a pie dentro de la historia.
  double inner(Chapter c) {
    var m = 0.0;
    final stops = c.stops;
    for (var i = 1; i < stops.length; i++) {
      m += _walkMeters(stops[i - 1], stops[i]);
    }
    return m;
  }

  ({double meters, double? startMeters, Duration listen, int stops}) _measure(
    List<Chapter> seq,
    GeoPoint? start,
  ) {
    var meters = 0.0;
    var listen = Duration.zero;
    var stops = 0;
    double? startMeters;
    for (var i = 0; i < seq.length; i++) {
      final c = seq[i];
      if (i == 0) {
        if (start != null) startMeters = walkingFrom(places, start, c.stops.first.id);
      } else {
        meters += _walkMeters(seq[i - 1].stops.last, c.stops.first);
      }
      meters += inner(c);
      listen += c.listen;
      stops += c.stops.length;
    }
    return (meters: meters, startMeters: startMeters, listen: listen, stops: stops);
  }

  Duration _walkTime(double meters, Pace pace) => walkingTime(meters, pace);

  /// Tiempo total de una secuencia: escuchar, mirar y caminar (incluido el
  /// camino desde el punto de partida).
  Duration timeOf(List<Chapter> seq, RouteRequest r) {
    final m = _measure(seq, r.start);
    return m.listen +
        Duration(minutes: lookMinutes * m.stops) +
        _walkTime(m.meters + (m.startMeters ?? 0), r.pace);
  }

  bool _overlaps(Candidate a, Candidate b) {
    for (final s in a.content.stops) {
      for (final t in b.content.stops) {
        if (_at(s).distanceTo(_at(t)) < 60) return true;
      }
    }
    return false;
  }

  double _score(Candidate c, List<Chapter> chosen, RouteRequest r) {
    final stops = c.content.mainStops;
    final fresh = stops.where((s) => !heard.contains(s.id)).length / stops.length;
    var score = 10 + 6 * fresh;
    if (r.surprise && chosen.every((x) => x.source.topicId != c.topicId)) score += 3;
    for (final x in chosen) {
      if (_overlaps(c, x.source)) score -= 8;
    }
    return score;
  }

  List<Candidate> _pool(RouteRequest r) => [
    for (final c in candidates)
      if (!r.avoid.contains(c.key) &&
          walkable(c) &&
          (r.surprise ? !notInSurprise.contains(c.topicId) : r.topics.contains(c.topicId)))
        c,
  ];

  /// Mejor orden de las historias: el de menos camino.
  List<Chapter> _bestOrder(List<Chapter> seq, RouteRequest r) {
    if (seq.length < 2 || seq.length > 7) return seq;
    var best = seq;
    var bestTime = timeOf(seq, r);
    void permute(List<Chapter> done, List<Chapter> rest) {
      if (rest.isEmpty) {
        final t = timeOf(done, r);
        if (t < bestTime) {
          best = List.of(done);
          bestTime = t;
        }
        return;
      }
      for (var i = 0; i < rest.length; i++) {
        permute([...done, rest[i]], [...rest]..removeAt(i));
      }
    }

    permute([], seq);
    return best;
  }

  bool _heardAll(Candidate c) =>
      heard.isNotEmpty && c.content.mainStops.every((s) => heard.contains(s.id));

  /// Si [c] cabe en algún hueco de [chosen] sin pasar de [budget].
  bool _fits(Candidate c, List<Chapter> chosen, RouteRequest r, Duration budget) {
    for (var pos = 0; pos <= chosen.length; pos++) {
      if (timeOf([...chosen]..insert(pos, Chapter(c)), r) <= budget) return true;
    }
    return false;
  }

  Proposal build(RouteRequest r) {
    final budget = Duration(minutes: r.minutes) + slack;
    final byKey = {for (final c in candidates) c.key: c};
    var chosen = <Chapter>[
      for (final k in r.must)
        if (byKey[k] != null) Chapter(byKey[k]!),
    ];
    chosen = _bestOrder(chosen, r);
    final pool = _pool(r);

    // Inserción voraz: en cada vuelta, la historia y la posición con más
    // interés por minuto añadido que sigan cabiendo. Las ya escuchadas
    // enteras solo entran si no cabe ninguna nueva.
    final tiers = [
      [
        for (final c in pool)
          if (!_heardAll(c)) c,
      ],
      [
        for (final c in pool)
          if (_heardAll(c)) c,
      ],
    ];
    while (true) {
      List<Chapter>? best;
      var bestRatio = double.negativeInfinity;
      final now = timeOf(chosen, r);
      for (final c in tiers.firstWhere(
        (t) =>
            t.any((c) => chosen.every((x) => x.source.key != c.key) && _fits(c, chosen, r, budget)),
        orElse: () => const [],
      )) {
        if (chosen.any((x) => x.source.key == c.key)) continue;
        for (var pos = 0; pos <= chosen.length; pos++) {
          final seq = [...chosen]..insert(pos, Chapter(c));
          final t = timeOf(seq, r);
          if (t > budget) continue;
          final added = (t - now).inSeconds / 60;
          final ratio = _score(c, chosen, r) / (added + 5);
          if (ratio > bestRatio) {
            bestRatio = ratio;
            best = seq;
          }
        }
      }
      if (best == null) break;
      chosen = _bestOrder(best, r);
    }

    // Si no cabe ninguna, la más rápida de hacer.
    var tooLong = false;
    if (chosen.isEmpty && pool.isNotEmpty) {
      final quickest = [...pool]
        ..sort((a, b) => timeOf([Chapter(a)], r).compareTo(timeOf([Chapter(b)], r)));
      chosen = [Chapter(quickest.first)];
      tooLong = true;
    }

    // Paradas opcionales, si queda tiempo.
    final leftOut = <Chapter>[];
    for (var i = 0; i < chosen.length; i++) {
      if (chosen[i].source.optionalStop == null) continue;
      final seq = [...chosen]..[i] = chosen[i].copyWith(withOptional: true);
      if (timeOf(seq, r) <= budget) {
        chosen = seq;
      } else {
        leftOut.add(chosen[i]);
      }
    }

    final m = _measure(chosen, r.start);
    final total = timeOf(chosen, r);
    return Proposal(
      request: r,
      chapters: chosen,
      listen: m.listen,
      look: Duration(minutes: lookMinutes * m.stops),
      walk: _walkTime(m.meters + (m.startMeters ?? 0), r.pace),
      meters: m.meters,
      startMeters: m.startMeters,
      notes: _explain(r, chosen, pool, leftOut, total, tooLong: tooLong),
      others: [
        for (final c in candidates)
          if (walkable(c) && chosen.every((x) => x.source.key != c.key)) c,
      ],
    );
  }

  /// La explicación, con plantillas: por qué estas historias y no otras.
  List<String> _explain(
    RouteRequest r,
    List<Chapter> chosen,
    List<Candidate> pool,
    List<Chapter> leftOut,
    Duration total, {
    required bool tooLong,
  }) {
    final notes = <String>[];
    if (chosen.isEmpty) {
      notes.add(
        pool.isEmpty && r.avoid.isNotEmpty
            ? 'Has quitado todas las historias de esta temática.'
            : 'No hay historias que encajen con lo que has pedido.',
      );
      return notes;
    }
    final picked = [
      for (final c in chosen)
        if (!r.must.contains(c.source.key)) c,
    ];
    if (picked.isNotEmpty) {
      final near = r.start != null ? ' y de ${r.startLabel ?? 'tu punto de partida'}' : '';
      notes.add(
        picked.length == 1
            ? 'Elegida por caber en ${r.minutes} minutos$near: ${_q(picked.first.source.title)}.'
            : 'Elegidas por estar cerca unas de otras$near y caber en '
                  '${r.minutes} minutos: ${_list([for (final c in picked) _q(c.source.title)])}.',
      );
    }
    final added = [
      for (final c in chosen)
        if (r.must.contains(c.source.key)) _q(c.source.title),
    ];
    if (added.isNotEmpty) {
      notes.add(
        '${_list(added)} ${added.length == 1 ? 'va' : 'van'} porque ${added.length == 1 ? 'la' : 'las'} añadiste.',
      );
    }
    if (tooLong) {
      notes.add(
        'Ninguna historia cabe en ${r.minutes} minutos; esta es la más rápida '
        '(unos ${total.inMinutes} min).',
      );
    } else if (total > Duration(minutes: r.minutes)) {
      notes.add('Se pasa un poco de ${r.minutes} minutos: unos ${total.inMinutes}.');
    }
    if (r.start != null) {
      final s = _measure(chosen, r.start).startMeters!;
      notes.add('Empieza a ${formatMeters(s)} de ${r.startLabel ?? 'tu punto de partida'}.');
    }
    for (final c in leftOut) {
      notes.add(
        'Sin la parada opcional ${_q(c.source.optionalStop!.title.replaceAll(' (opcional)', ''))} '
        '(de ${_q(c.source.title)}), para no pasar de ${r.minutes} minutos.',
      );
    }
    final rest = [
      for (final c in pool)
        if (chosen.every((x) => x.source.key != c.key)) c,
    ]..sort((a, b) => _score(b, chosen, r).compareTo(_score(a, chosen, r)));
    for (final c in rest.take(2)) {
      final far = chosen.every(
        (x) => _at(x.source.content.stops.first).distanceTo(_at(c.content.stops.first)) > 1500,
      );
      notes.add(
        far
            ? 'Se quedó fuera ${_q(c.title)}: queda lejos de las demás.'
            : 'Se quedó fuera ${_q(c.title)} para no pasar de ${r.minutes} minutos.',
      );
    }
    final unreachable = [
      for (final c in candidates)
        if (!walkable(c) && (r.surprise || r.topics.contains(c.topicId))) c,
    ];
    for (final c in unreachable) {
      final km = (_at(c.content.stops.first).distanceTo(_center) / 1000).round();
      notes.add('${_q(c.title)} no entra: está a unos $km km del centro y no se llega andando.');
    }
    final again = [
      for (final c in chosen)
        if (!r.must.contains(c.source.key) && _heardAll(c.source)) _q(c.source.title),
    ];
    if (again.isNotEmpty) {
      notes.add(
        '${_list(again)} ya ${again.length == 1 ? 'la has' : 'las has'} escuchado: '
        'no cabía ninguna historia nueva.',
      );
    } else if (pool.any(_heardAll)) {
      notes.add('Van primero las historias que aún no has escuchado.');
    }
    if (r.surprise) {
      notes.add(
        '«Sorpréndeme» mezcla temáticas, sin las misiones para peques ni las '
        'rutas de temporada: esas se eligen aparte.',
      );
    }
    final pace = r.pace.label.toLowerCase();
    notes.add(
      places.maps.isEmpty
          ? 'Los tiempos a pie son estimados: la distancia en línea recta, más un '
                '35 % por las calles, a ritmo $pace.'
          : 'Los metros a pie son los del camino más corto por las calles, con el '
                'mapa de OpenStreetMap; los minutos, a ritmo $pace.',
    );
    return notes;
  }

  static String _q(String s) => '«$s»';

  static String _list(List<String> items) => switch (items.length) {
    0 => '',
    1 => items.first,
    _ => '${items.sublist(0, items.length - 1).join(', ')} y ${items.last}',
  };
}

/// Metros a pie entre dos puntos: la línea recta y un tercio más por las
/// calles ([RouteBuilder.detour]). Es una estimación, no un camino real.
double walkingMeters(GeoPoint a, GeoPoint b) => a.distanceTo(b) * RouteBuilder.detour;

/// Metros a pie entre dos paradas: por las calles, si su ciudad tiene mapa
/// ([CityMap.stopMeters]); si no, la estimación de [walkingMeters].
double walkingBetween(StopPlaces places, String from, String to) {
  for (final m in places.maps) {
    if (m.stopMeters(from, to) case final meters?) return meters;
  }
  return walkingMeters(places.of(from)!, places.of(to)!);
}

/// Metros a pie de un punto cualquiera (la salida) a una parada: por las
/// calles si el punto está dentro del mapa de su ciudad; si no, estimados.
double walkingFrom(StopPlaces places, GeoPoint from, String to) {
  final at = places.of(to)!;
  final map = places.mapOf(to);
  if (map != null && map.covers(from)) {
    if (map.meters(from, at) case final meters?) return meters;
  }
  return walkingMeters(from, at);
}

/// Lo que se tarda en andar esos metros a ese ritmo.
Duration walkingTime(double meters, Pace pace) =>
    Duration(seconds: (meters / pace.metersPerMinute * 60).round());

/// «350 m», «1,2 km». Redondea a 50 m: no hay más precisión que esa.
String formatMeters(double m) => m >= 1000
    ? '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'
    : '${math.max(50, (m / 50).round() * 50)} m';
