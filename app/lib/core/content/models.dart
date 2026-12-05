import 'package:trigger_engine/trigger_engine.dart';

/// Naturaleza editorial de un segmento (docs/content/editorial-guidelines.md).
enum Nature {
  documented('Hecho documentado'),
  legend('Leyenda'),
  interpretation('Interpretación'),
  recreation('Recreación'),
  fiction('Ficción'),

  /// Etiqueta interna sin sello: lo que se ve hoy, instrucciones, resúmenes.
  orientation('Orientación');

  const Nature(this.label);

  final String label;

  bool get hasSeal => this != orientation;
}

/// Fragmento del guion con una naturaleza editorial.
class Segment {
  const Segment({
    required this.id,
    required this.label,
    required this.natures,
    required this.paragraphs,
    this.speakers = const [],
  });

  /// Número del guion, por ejemplo «1.3».
  final String id;

  /// Rótulo tal como aparece en el guion.
  final String label;
  final List<Nature> natures;

  /// Texto locutado, por párrafos, sin las acotaciones de interpretación.
  final List<String> paragraphs;

  /// Personaje que dice cada párrafo en las escenas (`**Nombre:**` en el
  /// guion); vacío o `null` si lo dice el narrador.
  final List<String?> speakers;

  String? speakerOf(int paragraph) => paragraph < speakers.length ? speakers[paragraph] : null;

  /// Fuentes que cita el rótulo («Hecho documentado · F2, F7» → F2 y F7).
  List<String> get sourceIds => [for (final m in RegExp(r'\bF\d+\b').allMatches(label)) m[0]!];

  int get wordCount => paragraphs.fold(0, (n, p) => n + countWords(p));

  /// Sellos visibles (sin Orientación).
  List<Nature> get seals => [
    for (final n in natures)
      if (n.hasSeal) n,
  ];
}

/// Una parada de la ruta (o la presentación y el cierre).
class StopContent {
  const StopContent({
    required this.id,
    required this.number,
    required this.title,
    required this.mode,
    required this.duration,
    required this.segments,
    this.observation,
    this.walkNote,
    this.optional = false,
  });

  /// Identificador estable y único entre rutas: la carpeta de la ruta, una
  /// barra y el nombre del archivo sin extensión (`pilot-r1/01-torre…`).
  final String id;

  /// Nombre del archivo sin extensión (el bloque de la grabación).
  String get file => id.substring(id.lastIndexOf('/') + 1);
  final int number;
  final String title;
  final ActivationMode mode;

  /// Duración estimada que indica el guion.
  final Duration duration;
  final List<Segment> segments;

  /// Qué mirar, si la parada tiene observación.
  final String? observation;

  /// Lo que dice el guion del tramo previo, si lo indica.
  final String? walkNote;
  final bool optional;

  int get wordCount => segments.fold(0, (n, s) => n + s.wordCount);

  /// Naturalezas que aparecen en la parada, en orden y sin repetir.
  List<Nature> get natures {
    final out = <Nature>[];
    for (final s in segments) {
      for (final n in s.seals) {
        if (!out.contains(n)) out.add(n);
      }
    }
    return out;
  }
}

/// Fuente citada en el README de la ruta.
class Source {
  const Source({
    required this.id,
    required this.citation,
    required this.kind,
    required this.status,
  });

  final String id;
  final String citation;
  final String kind;

  /// Cómo se consultó (por ejemplo, «No consultada»).
  final String status;
}

/// Una ruta completa con su presentación, paradas y cierre.
class RouteContent {
  const RouteContent({
    required this.key,
    required this.title,
    required this.intro,
    required this.stops,
    required this.closingFull,
    required this.closingShort,
    required this.sources,
    this.closingFile = 'cierre',
  });

  /// Carpeta de los guiones (`scripts` en city.json), única entre rutas.
  final String key;
  final String title;
  final StopContent intro;
  final List<StopContent> stops;

  /// Cierre con la parada opcional y sin ella (el mismo si no hay opcional).
  final Segment closingFull;
  final Segment closingShort;
  final List<Source> sources;

  /// Nombre del archivo del cierre, sin extensión.
  final String closingFile;

  List<StopContent> get mainStops => [
    for (final s in stops)
      if (!s.optional) s,
  ];

  Duration get totalDuration =>
      stops.fold(intro.duration + const Duration(seconds: 30), (d, s) => d + s.duration);

  List<Nature> get natures {
    final out = <Nature>[];
    for (final s in stops) {
      for (final n in s.natures) {
        if (!out.contains(n)) out.add(n);
      }
    }
    return out;
  }
}

int countWords(String text) => RegExp(r"[\p{L}\p{N}]+", unicode: true).allMatches(text).length;
