import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../content/models.dart';
import 'route_builder.dart';

/// Monta una ruta que el reproductor sabe recorrer a partir de los capítulos.
///
/// Cada historia conserva su presentación y su cierre: la presentación de la
/// primera es la de la ruta; las de las demás suenan al llegar a su primera
/// parada, y el cierre de cada una, al acabar su última parada (el de la
/// última es el cierre de la ruta). Las paradas conservan su identificador,
/// así que los sellos y los puntos marcados son los de siempre.
RouteContent composeRoute(
  List<Chapter> chapters, {
  required String key,
  required String title,
  String Function(Chapter next)? walkNote,
}) {
  final stops = <StopContent>[];
  var n = 0;
  for (var ci = 0; ci < chapters.length; ci++) {
    final c = chapters[ci];
    final list = c.stops;
    for (var i = 0; i < list.length; i++) {
      final s = list[i];
      final opensChapter = i == 0 && ci > 0;
      final closesChapter = i == list.length - 1 && ci < chapters.length - 1;
      stops.add(
        StopContent(
          id: s.id,
          number: ++n,
          title: s.title.replaceAll(' (opcional)', ''),
          mode: s.mode,
          duration: s.duration,
          segments: [
            if (opensChapter) ...c.source.content.intro.segments,
            ...s.segments,
            if (closesChapter) c.closing,
          ],
          observation: s.observation,
          walkNote: opensChapter ? walkNote?.call(c) : s.walkNote,
        ),
      );
    }
  }
  final last = chapters.last.closing;
  return RouteContent(
    key: key,
    title: title,
    intro: chapters.first.source.content.intro,
    stops: stops,
    closingFull: last,
    closingShort: last,
    sources: [for (final c in chapters) ...c.source.content.sources],
  );
}

/// Nombre de la salida de una ruta guardada que se creó «desde donde estoy».
const savedHereLabel = 'donde creaste la ruta';

/// Una ruta creada y guardada en el móvil: qué historias lleva y cómo se
/// pidió, para poder rehacerla.
class SavedRoute {
  const SavedRoute({
    required this.id,
    required this.title,
    required this.created,
    required this.chapters,
    required this.minutes,
    required this.pace,
    this.start,
    this.startLabel,
  });

  final String id;
  final String title;
  final DateTime created;

  /// Clave de cada historia y si lleva su parada opcional.
  final List<({String route, bool optional})> chapters;
  final int minutes;
  final Pace pace;

  /// Punto de partida que se eligió al crearla; `null` si daba igual (y en
  /// las guardadas antes de la 0.9.1). Solo se guarda en el móvil.
  final GeoPoint? start;

  /// Cómo se llama esa salida: un sitio de la lista o [savedHereLabel].
  final String? startLabel;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'created': created.toIso8601String(),
    'minutes': minutes,
    'pace': pace.name,
    'chapters': [
      for (final c in chapters) {'route': c.route, 'optional': c.optional},
    ],
    if (start case final s?) 'start': {'lat': s.latitude, 'lon': s.longitude},
    if (start != null && startLabel != null) 'startLabel': startLabel,
  };

  factory SavedRoute.fromJson(Map<String, Object?> json) {
    final start = switch (json['start']) {
      {'lat': final num lat, 'lon': final num lon} => GeoPoint(lat.toDouble(), lon.toDouble()),
      _ => null,
    };
    return SavedRoute(
      id: json['id'] as String,
      title: json['title'] as String,
      created: DateTime.parse(json['created'] as String),
      minutes: json['minutes'] as int,
      pace: Pace.values.firstWhere((p) => p.name == json['pace'], orElse: () => Pace.normal),
      chapters: [
        for (final raw in json['chapters'] as List)
          (route: (raw as Map)['route'] as String, optional: raw['optional'] == true),
      ],
      start: start,
      startLabel: start == null ? null : json['startLabel'] as String?,
    );
  }
}
