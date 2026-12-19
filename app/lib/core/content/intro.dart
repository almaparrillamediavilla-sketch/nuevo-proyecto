import 'dart:convert';

import 'package:flutter/services.dart';

/// La intro grabada de la app: un audio con escenas y, dentro de cada una,
/// los momentos en que el narrador dice lo que se anima en la pantalla.
///
/// Sale de `assets/content/audio/intro--manifest.json`, la copia de
/// `content/intro/audio/manifest.json` (`tool/sync_content.dart`), con los
/// tiempos que escribe `tools/audio/escena/intro.py` al mezclar el audio: si
/// se vuelve a grabar, la pantalla sigue al audio nuevo sin tocar el código.
class IntroTimeline {
  const IntroTimeline({
    required this.audio,
    required this.duration,
    required this.scenes,
    required this.cues,
  });

  static const manifest = 'assets/content/audio/intro--manifest.json';

  /// Archivo de audio, dentro de los recursos de la app.
  final String audio;

  /// Segundos.
  final double duration;
  final List<IntroScene> scenes;

  /// Segundo de la mezcla en que se dice cada palabra marcada.
  final Map<String, double> cues;

  /// Escena que toca en el segundo [t].
  int sceneAt(double t) {
    var i = 0;
    while (i + 1 < scenes.length && scenes[i + 1].start <= t) {
      i++;
    }
    return i;
  }

  /// Segundo en que acaba la escena [i].
  double sceneEnd(int i) => i + 1 < scenes.length ? scenes[i + 1].start : duration;

  static IntroTimeline parse(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    final intro = json['intro'] as Map<String, Object?>;
    double n(Object? v) => (v as num).toDouble();
    return IntroTimeline(
      audio: 'assets/content/audio/${intro['file']}',
      duration: n(intro['duration']),
      scenes: [
        for (final raw in intro['scenes'] as List)
          if (raw case {'id': final String id, 'start': final num start, 'text': final String text})
            IntroScene(
              id: id,
              start: start.toDouble(),
              speech: switch (raw['speech']) {
                [final num a, final num b] => (a.toDouble(), b.toDouble()),
                _ => (start.toDouble(), start.toDouble()),
              },
              text: text,
            ),
      ],
      cues: {
        for (final raw in intro['cues'] as List? ?? const [])
          if (raw case {'id': final String id, 'at': final num at}) id: at.toDouble(),
      },
    );
  }

  /// Null si no está o no se entiende: la intro sigue, en silencio y con
  /// tiempos aproximados.
  static Future<IntroTimeline?> load(AssetBundle bundle) async {
    try {
      final timeline = parse(await bundle.loadString(manifest, cache: false));
      return timeline.scenes.isEmpty ? null : timeline;
    } on Object {
      return null;
    }
  }
}

class IntroScene {
  const IntroScene({
    required this.id,
    required this.start,
    required this.speech,
    required this.text,
  });

  final String id;

  /// Segundo en que la pantalla pasa a esta escena (en la pausa de antes de
  /// que hable el narrador).
  final double start;

  /// Cuándo empieza y acaba de hablar el narrador.
  final (double, double) speech;

  /// Lo que dice, para los subtítulos.
  final String text;
}
