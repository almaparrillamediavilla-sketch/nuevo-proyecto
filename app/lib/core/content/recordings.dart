import 'dart:convert';

import 'models.dart';

/// Un párrafo grabado: su trozo del archivo de audio de su bloque.
class RecordedClip {
  const RecordedClip({
    required this.text,
    required this.asset,
    required this.start,
    required this.end,
    required this.speechStart,
    required this.speechEnd,
  });

  final String text;
  final String asset;

  /// Corte del archivo: a mitad de las pausas que rodean el párrafo.
  final Duration start;
  final Duration end;

  /// Dónde empieza y acaba la voz, para calcular la palabra en curso.
  final Duration speechStart;
  final Duration speechEnd;
}

/// Grabaciones de la ruta, párrafo a párrafo.
///
/// Se leen de `audio/manifest.json`, en la carpeta de los guiones de la ruta. Un bloque solo se
/// usa si su texto sigue siendo el que se grabó (misma huella), si se conocen
/// los cortes entre párrafos y si su archivo va dentro de la app. Si no, ese
/// bloque se lee con la voz del móvil.
class Recordings {
  const Recordings._(this._byText, {required this.complete, required this.skipped, this.credit});

  static const empty = Recordings._({}, complete: false, skipped: {});

  /// Grabaciones de cada texto: más de una si el mismo párrafo está en varios
  /// bloques (como «Hasta aquí, la escena.»).
  final Map<String, List<RecordedClip>> _byText;

  /// Todos los bloques de la ruta tienen grabación válida.
  final bool complete;

  /// Bloques descartados y el motivo.
  final Map<String, String> skipped;

  /// Atribución que pide el plan gratuito de ElevenLabs.
  final String? credit;

  bool get isEmpty => _byText.isEmpty;

  /// Párrafos distintos que tienen grabación.
  int get clipCount => _byText.length;

  /// Grabación de [text]: el párrafo entero o su final (al reanudar a mitad de
  /// párrafo). `skip` es el número de caracteres del principio que se saltan.
  /// Si el texto está grabado en más de un bloque, se elige la que sigue a
  /// [after], el último trozo que sonó: la que empieza donde acabó o, si no,
  /// una del mismo archivo.
  ({RecordedClip clip, int skip})? find(String text, {RecordedClip? after}) {
    final exact = _byText[text];
    if (exact != null) return (clip: _pick(exact, after), skip: 0);
    if (text.isEmpty) return null;
    final partial = [
      for (final clips in _byText.values)
        for (final c in clips)
          if (c.text.length > text.length && c.text.endsWith(text)) c,
    ];
    if (partial.isEmpty) return null;
    final clip = _pick(partial, after);
    return (clip: clip, skip: clip.text.length - text.length);
  }

  static RecordedClip _pick(List<RecordedClip> clips, RecordedClip? after) {
    if (clips.length == 1 || after == null) return clips.first;
    RecordedClip? sameFile;
    for (final c in clips) {
      if (c.asset != after.asset) continue;
      if (c.start == after.end) return c;
      sameFile ??= c;
    }
    return sameFile ?? clips.first;
  }

  /// Lo que dura la grabación de [text], si la hay.
  Duration? durationOf(String text) {
    final c = _byText[text]?.first;
    return c == null ? null : c.end - c.start;
  }

  /// Las grabaciones de varias rutas juntas, para una ruta a medida.
  static Recordings merge(Iterable<Recordings> all) {
    final byText = <String, List<RecordedClip>>{};
    for (final r in all) {
      for (final e in r._byText.entries) {
        (byText[e.key] ??= []).addAll(e.value);
      }
    }
    return Recordings._(
      byText,
      complete: all.isNotEmpty && all.every((r) => r.complete),
      skipped: {for (final r in all) ...r.skipped},
      credit: all.map((r) => r.credit).nonNulls.firstOrNull,
    );
  }

  /// Bloques grabados de la ruta, en el orden en que se generaron.
  /// Las claves son los nombres de archivo (sin la carpeta de la ruta). Si el
  /// cierre tiene dos versiones, `<cierre>-largo` y `<cierre>-corto`.
  static Map<String, List<String>> blocksOf(RouteContent route) => {
    route.intro.file: [for (final s in route.intro.segments) ...s.paragraphs],
    for (final stop in route.stops) stop.file: [for (final s in stop.segments) ...s.paragraphs],
    if (identical(route.closingFull, route.closingShort))
      route.closingFile: route.closingFull.paragraphs
    else ...{
      '${route.closingFile}-largo': route.closingFull.paragraphs,
      '${route.closingFile}-corto': route.closingShort.paragraphs,
    },
  };

  /// Huella del texto de un bloque: FNV-1a de 32 bits sobre los párrafos en
  /// UTF-8, separados por una línea en blanco (como se enviaron a ElevenLabs).
  static String fingerprint(List<String> paragraphs) {
    var h = 0x811c9dc5;
    for (final b in utf8.encode(paragraphs.join('\n\n'))) {
      h ^= b;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }

  /// Valida el manifiesto contra la ruta. [asset] da la ruta del audio dentro
  /// de la app a partir del archivo del manifiesto y [available] son los
  /// recursos que existen.
  static Recordings fromManifest(
    Map<String, Object?> manifest,
    RouteContent route, {
    required String Function(String file) asset,
    required Set<String> available,
  }) {
    final expected = blocksOf(route);
    final byText = <String, List<RecordedClip>>{};
    final skipped = <String, String>{};
    final valid = <String>{};
    for (final raw in (manifest['blocks'] as List? ?? const [])) {
      final b = raw as Map<String, Object?>;
      final id = b['id'] as String;
      final paragraphs = expected[id];
      final path = asset(b['file'] as String);
      final starts = _seconds(b['starts']);
      final ends = _seconds(b['ends']);
      final duration = _duration(b['duration'] as num);
      final problem = switch (paragraphs) {
        null => 'no es un bloque de la ruta',
        _ when paragraphs.length != b['paragraphs'] =>
          'el guion tiene ${paragraphs.length} párrafos y la grabación ${b['paragraphs']}',
        _ when fingerprint(paragraphs) != b['fingerprint'] =>
          'el guion ha cambiado desde la grabación',
        _ when starts == null || ends == null => 'faltan los cortes entre párrafos',
        _ when starts.length != paragraphs.length || ends.length != paragraphs.length =>
          'los cortes no cuadran con los párrafos',
        _ when !available.contains(path) => 'falta el archivo de audio',
        _ => null,
      };
      if (problem != null) {
        skipped[id] = problem;
        continue;
      }
      final n = paragraphs!.length;
      Duration cut(int i) {
        if (i == 0) return Duration.zero;
        if (i == n) return duration;
        return (ends![i - 1] + starts![i]) ~/ 2;
      }

      for (var i = 0; i < n; i++) {
        (byText[paragraphs[i]] ??= []).add(
          RecordedClip(
            text: paragraphs[i],
            asset: path,
            start: cut(i),
            end: cut(i + 1),
            speechStart: starts![i],
            speechEnd: ends![i],
          ),
        );
      }
      valid.add(id);
    }
    for (final id in expected.keys) {
      if (!valid.contains(id)) skipped.putIfAbsent(id, () => 'sin grabación');
    }
    return Recordings._(
      byText,
      complete: valid.length == expected.length,
      skipped: skipped,
      credit: byText.isEmpty ? null : manifest['credit'] as String?,
    );
  }

  static Duration _duration(num seconds) =>
      Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round());

  static List<Duration>? _seconds(Object? list) =>
      list is List ? [for (final s in list) _duration(s as num)] : null;
}
