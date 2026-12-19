import '../content/catalog.dart';
import '../content/models.dart';
import '../content/places.dart';
import 'route_plan.dart';

/// Lo que se compara de una ruta en las listas. Todo sale del catálogo, de
/// los guiones ya cargados y de `places.json`, sin conexión: si un dato no
/// existe, queda en `null` y la tarjeta no lo enseña.
class RouteFacts {
  const RouteFacts._({
    required this.entry,
    required this.city,
    required this.content,
    required this.total,
    required this.start,
    required this.keywords,
  });

  factory RouteFacts.of(
    RouteEntry entry, {
    City? city,
    RouteContent? content,
    StopPlaces places = StopPlaces.empty,
  }) {
    Duration? total;
    if (content != null && content.stops.isNotEmpty) {
      final plan = RoutePlan.of(content, places: places);
      // Sin ningún punto no se sabe cuánto se camina: mejor no dar el total.
      if (plan.unlocated < plan.stops.length) total = plan.total(content.totalDuration);
    }
    return RouteFacts._(
      entry: entry,
      city: city,
      content: content,
      total: total,
      start: content == null ? null : startPlaceOf(entry),
      keywords: normalizeForSearch(
        [
          entry.title,
          entry.pitch,
          entry.topic.name,
          ?city?.name,
          for (final p in entry.places) p.name,
          for (final s in content?.stops ?? const <StopContent>[]) s.title,
        ].join(' '),
      ),
    );
  }

  final RouteEntry entry;
  final City? city;

  /// Guiones, si la ruta se puede recorrer.
  final RouteContent? content;

  /// Duración total estimada (escuchar, mirar y caminar a ritmo normal), la
  /// misma que da «Ver la ruta».
  final Duration? total;

  /// Dónde empieza: el primer lugar de la ruta en el catálogo.
  final String? start;

  /// Título, frase, temática, ciudad y lugares, sin tildes ni mayúsculas.
  final String keywords;

  /// Paradas que cuentan para terminar la ruta, y aparte las opcionales.
  int? get stops => content?.mainStops.length;
  int get optionalStops => (content?.stops.length ?? 0) - (stops ?? 0);

  /// Todas las palabras de [query] están, aunque sea a medias («malmu»).
  bool matchesText(String query) {
    final words = normalizeForSearch(query).split(' ').where((w) => w.isNotEmpty);
    return words.every(keywords.contains);
  }
}

/// Nombre corto del primer lugar de la ruta: «Plaza de Don Gome: el farol
/// del marqués» → «Plaza de Don Gome».
String? startPlaceOf(RouteEntry entry) {
  final name = entry.places.firstOrNull?.name;
  if (name == null) return null;
  final cut = name.indexOf(RegExp('[:,]'));
  return (cut > 0 ? name.substring(0, cut) : name).trim();
}

/// Minúsculas, sin tildes ni signos, para buscar sin que importe cómo se
/// escribe («cordoba» encuentra «Córdoba»).
String normalizeForSearch(String text) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final letter = RegExp(r'[\p{L}\p{N}]', unicode: true);
  final out = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final c = String.fromCharCode(rune);
    final i = from.indexOf(c);
    out.write(i >= 0 ? to[i] : (letter.hasMatch(c) ? c : ' '));
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Tramos de duración total para filtrar. Explorar enseña solo los que
/// tienen alguna ruta en la ciudad.
enum DurationBand {
  upTo20('Hasta 20 min', null, 20),
  from20to40('De 20 a 40 min', 20, 40),
  from40to60('De 40 a 60 min', 40, 60),
  over60('Más de 1 hora', 60, null);

  const DurationBand(this.label, this.above, this.upTo);

  final String label;

  /// Minutos: más de [above] y hasta [upTo], incluido.
  final int? above;
  final int? upTo;

  bool contains(Duration d) {
    final m = (d.inSeconds / 60).round();
    return (above == null || m > above!) && (upTo == null || m <= upTo!);
  }
}

/// Búsqueda y filtros de Explorar.
///
/// Para añadir zona, distancia o accesibilidad cuando estén en el contenido
/// (Fase B): un campo aquí, su condición en [matches] y su fila de píldoras
/// en Explorar.
class RouteFilter {
  const RouteFilter({this.text = '', this.topicId, this.duration});

  static const none = RouteFilter();

  final String text;
  final String? topicId;
  final DurationBand? duration;

  bool get hasText => text.trim().isNotEmpty;
  bool get isEmpty => !hasText && topicId == null && duration == null;

  bool matches(RouteFacts f) =>
      (topicId == null || f.entry.topic.id == topicId) &&
      (duration == null || (f.total != null && duration!.contains(f.total!))) &&
      f.matchesText(text);

  RouteFilter withText(String value) =>
      RouteFilter(text: value, topicId: topicId, duration: duration);
  RouteFilter withTopic(String? value) =>
      RouteFilter(text: text, topicId: value, duration: duration);
  RouteFilter withDuration(DurationBand? value) =>
      RouteFilter(text: text, topicId: topicId, duration: value);
}

/// Cuánto se ha escuchado de una ruta. Sale de los sellos del pasaporte (uno
/// por parada escuchada entera); las paradas opcionales no cuentan para
/// terminarla.
class RouteProgress {
  const RouteProgress._({
    required this.heard,
    required this.total,
    required this.next,
    required this.last,
  });

  factory RouteProgress.of(RouteContent content, Map<String, DateTime> stamps) {
    final main = content.mainStops;
    DateTime? last;
    for (final s in content.stops) {
      final at = stamps[s.id];
      if (at != null && (last == null || at.isAfter(last))) last = at;
    }
    return RouteProgress._(
      heard: main.where((s) => stamps.containsKey(s.id)).length,
      total: main.length,
      next: main.where((s) => !stamps.containsKey(s.id)).firstOrNull,
      last: last,
    );
  }

  /// Paradas (no opcionales) con sello y cuántas son.
  final int heard;
  final int total;

  /// La primera parada que falta por escuchar.
  final StopContent? next;

  /// Último sello de la ruta.
  final DateTime? last;

  bool get started => last != null;
  bool get finished => total > 0 && heard == total;
  bool get inProgress => started && !finished;
}
