import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/recordings.dart';
import 'package:ruta_app/core/services/recorded_narrator.dart';

import 'package:ruta_app/core/app_state.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeNarrator;

/// Como los nombra ContentRepository.loadRecordings.
const _prefix = 'assets/content/audio/pilot-r1--';

class FakeClipPlayer implements ClipPlayer {
  final played = <(String, Duration, Duration)>[];
  void Function(Duration)? position;
  Completer<bool>? _pending;
  int stops = 0;

  @override
  Future<bool> play(
    String asset,
    Duration start,
    Duration end, {
    void Function(Duration position)? onPosition,
  }) {
    played.add((asset, start, end));
    position = onPosition;
    _pending?.complete(false);
    return (_pending = Completer<bool>()).future;
  }

  void finish() {
    final p = _pending;
    _pending = null;
    p?.complete(true);
  }

  @override
  Future<void> stop() async {
    stops++;
    final p = _pending;
    _pending = null;
    p?.complete(false);
  }

  @override
  Future<void> dispose() async {}
}

Duration _s(num seconds) => Duration(microseconds: (seconds * 1e6).round());

void main() {
  final route = loadRealRoute();
  final manifest = jsonDecode(
    File('../content/cities/cordoba/pilot-r1/audio/manifest.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final blocks = [for (final b in manifest['blocks'] as List) b as Map<String, Object?>];
  final allFiles = {for (final b in blocks) '$_prefix${b['file']}'};

  Recordings build({Set<String>? available, Map<String, Object?>? from}) => Recordings.fromManifest(
    from ?? manifest,
    route,
    asset: (file) => '$_prefix$file',
    available: available ?? allFiles,
  );

  test('el manifiesto corresponde a los guiones actuales', () {
    final expected = Recordings.blocksOf(route);
    expect(blocks.map((b) => b['id']), unorderedEquals(expected.keys));
    for (final b in blocks) {
      final paragraphs = expected[b['id']]!;
      expect(b['paragraphs'], paragraphs.length, reason: '${b['id']}');
      expect(
        b['fingerprint'],
        Recordings.fingerprint(paragraphs),
        reason: '${b['id']}: el guion ha cambiado; hay que volver a grabarlo',
      );
    }
  });

  test('los cortes de cada bloque van en orden y dentro del audio', () {
    for (final b in blocks) {
      final starts = (b['starts'] as List).cast<num>();
      final ends = (b['ends'] as List).cast<num>();
      for (var i = 0; i < starts.length; i++) {
        expect(starts[i], lessThan(ends[i]), reason: '${b['id']} párrafo ${i + 1}');
        if (i > 0) expect(ends[i - 1], lessThanOrEqualTo(starts[i]), reason: '${b['id']}');
      }
      expect(ends.last, lessThanOrEqualTo(b['duration'] as num), reason: '${b['id']}');
    }
  });

  test('usa todos los bloques con su archivo', () {
    final r = build();
    expect(r.complete, isTrue);
    expect(r.skipped, isEmpty);
    // Los dos cierres acaban con la misma frase: una sola grabación para ella.
    final distinct = Recordings.blocksOf(route).values.expand((p) => p).toSet();
    expect(r.clipCount, distinct.length);
    expect(r.credit, contains('ElevenLabs'));

    final torre = '${_prefix}01-torre-de-la-malmuerta.mp3';
    final partial = build(available: allFiles.difference({torre}));
    expect(partial.complete, isFalse);
    expect(partial.skipped, {'01-torre-de-la-malmuerta': 'falta el archivo de audio'});

    final none = build(available: const {});
    expect(none.isEmpty, isTrue);
    expect(none.credit, isNull);
  });

  test('corta a mitad de las pausas entre párrafos', () {
    final intro = Recordings.blocksOf(route)['00-presentacion']!;
    final r = build();
    final first = r.find(intro[0])!.clip;
    final second = r.find(intro[1])!.clip;
    final last = r.find(intro.last)!.clip;
    expect(first.asset, '${_prefix}00-presentacion.mp3');
    expect(first.start, Duration.zero);
    expect(second.start, _s((6.676 + 7.26) / 2));
    expect(first.end, second.start);
    expect(second.speechStart, _s(7.26));
    expect(last.end, _s(51.017));
  });

  test('descarta un bloque cuyo guion cambió', () {
    final changed = jsonDecode(jsonEncode(manifest)) as Map<String, Object?>;
    final intro = (changed['blocks'] as List).first as Map<String, Object?>;
    intro['fingerprint'] = '00000000';
    final r = build(from: changed);
    expect(r.skipped['00-presentacion'], 'el guion ha cambiado desde la grabación');
    final text = Recordings.blocksOf(route)['00-presentacion']![0];
    expect(r.find(text), isNull);
  });

  test('descarta un bloque sin cortes entre párrafos', () {
    final changed = jsonDecode(jsonEncode(manifest)) as Map<String, Object?>;
    final intro = (changed['blocks'] as List).first as Map<String, Object?>;
    intro['starts'] = null;
    final r = build(from: changed);
    expect(r.skipped['00-presentacion'], 'faltan los cortes entre párrafos');
    expect(r.complete, isFalse);
  });

  group('RecordedNarrator', () {
    late FakeClipPlayer player;
    late FakeNarrator fallback;
    late RecordedNarrator narrator;
    final intro = Recordings.blocksOf(route)['00-presentacion']!;

    setUp(() async {
      player = FakeClipPlayer();
      fallback = FakeNarrator(autoComplete: false);
      // Sin el audio de la torre, para probar la voz del móvil.
      final recordings = build(
        available: allFiles.difference({'${_prefix}01-torre-de-la-malmuerta.mp3'}),
      );
      narrator = RecordedNarrator(recordings: recordings, player: player, fallback: fallback);
      await narrator.init();
    });

    test('suena la grabación del párrafo', () async {
      final done = narrator.speak(intro[1]);
      await Future<void>.delayed(Duration.zero);
      expect(player.played.single.$1, '${_prefix}00-presentacion.mp3');
      expect(player.played.single.$2, _s((6.676 + 7.26) / 2));
      expect(fallback.spoken, isEmpty);
      player.finish();
      expect(await done, isTrue);
    });

    test('al reanudar a mitad de párrafo empieza en proporción', () async {
      final text = intro[1];
      final skip = text.length ~/ 2;
      unawaited(narrator.speak(text.substring(skip)));
      await Future<void>.delayed(Duration.zero);
      final start = player.played.single.$2;
      final expected = 7.26 + (19.74 - 7.26) * skip / text.length;
      expect(start.inMilliseconds / 1000, closeTo(expected, 0.002));
    });

    test('la posición avanza la palabra en curso', () async {
      final offsets = <int>[];
      unawaited(narrator.speak(intro[1], onProgress: offsets.add));
      await Future<void>.delayed(Duration.zero);
      player.position!(_s(7.26));
      player.position!(_s((7.26 + 19.74) / 2));
      player.position!(_s(40));
      expect(offsets, [0, (intro[1].length / 2).round(), intro[1].length]);
    });

    test('lo no grabado se lee con la voz del móvil', () async {
      unawaited(narrator.speak('Has llegado: Torre de la Malmuerta.'));
      await Future<void>.delayed(Duration.zero);
      expect(fallback.spoken, ['Has llegado: Torre de la Malmuerta.']);
      expect(player.played, isEmpty);

      final torre = Recordings.blocksOf(route)['01-torre-de-la-malmuerta']!;
      unawaited(narrator.speak(torre.first));
      await Future<void>.delayed(Duration.zero);
      expect(fallback.spoken.last, torre.first);

      await narrator.stop();
      expect(fallback.stops, 1);
      expect(player.stops, greaterThan(0));
    });

    test('un párrafo grabado en dos bloques suena del bloque en curso', () async {
      // Los dos cierres acaban con la misma frase, grabada en cada uno.
      final blocks = Recordings.blocksOf(route);
      expect(blocks['05-cierre-largo']!.last, blocks['05-cierre-corto']!.last);
      for (final id in ['05-cierre-corto', '05-cierre-largo', '05-cierre-corto']) {
        for (final p in blocks[id]!) {
          unawaited(narrator.speak(p));
          await Future<void>.delayed(Duration.zero);
          expect(player.played.last.$1, '$_prefix$id.mp3');
          player.finish();
        }
      }
    });

    test('sin voz del móvil, solo hay voz si todo está grabado', () async {
      final mute = _MuteNarrator();
      final full = RecordedNarrator(recordings: build(), player: player, fallback: mute);
      expect(await full.init(), isTrue);
      final partial = RecordedNarrator(
        recordings: build(available: allFiles.difference({'${_prefix}00-presentacion.mp3'})),
        player: player,
        fallback: mute,
      );
      expect(await partial.init(), isFalse);
      expect(await partial.speak('Has llegado.'), isFalse);
    });
  });

  test('«Tabernas y mercados» está grabada entera y cuadra con sus guiones', () {
    final tabernas = loadRealRoute('tabernas');
    final m = jsonDecode(
      File('../content/cities/cordoba/tabernas/audio/manifest.json').readAsStringSync(),
    ) as Map<String, Object?>;
    const prefix = 'assets/content/audio/tabernas--';
    final r = Recordings.fromManifest(
      m,
      tabernas,
      asset: (file) => '$prefix$file',
      available: {
        for (final b in m['blocks'] as List) '$prefix${(b as Map<String, Object?>)['file']}',
      },
    );
    final potro = Recordings.blocksOf(tabernas)['01-posada-del-potro']!;
    final tabernasEntry = loadRealCatalog().playable.firstWhere((e) => e.scripts == 'tabernas');
    expect(r.skipped, isEmpty, reason: 'toda la ruta está grabada');
    expect(r.complete, isTrue);
    expect(
      LoadedRoute(entry: tabernasEntry, content: tabernas, recordings: r).voiceNote,
      contains('toda la ruta'),
    );
    final partial = Recordings.fromManifest(
      m,
      tabernas,
      asset: (file) => '$prefix$file',
      available: {'${prefix}01-posada-del-potro.mp3'},
    );
    expect(
      LoadedRoute(entry: tabernasEntry, content: tabernas, recordings: partial).voiceNote,
      startsWith('hay voz grabada en 1 de 5 partes'),
    );
    expect(
      LoadedRoute(entry: tabernasEntry, content: tabernas).voiceNote,
      contains('todavía no hay voz grabada'),
    );
    expect(r.credit, contains('ElevenLabs'));
    // Los cortes van seguidos: el audio entero, sin huecos ni solapes.
    final clips = [for (final p in potro) r.find(p)!.clip];
    expect(clips.first.start, Duration.zero);
    for (var i = 1; i < clips.length; i++) {
      expect(clips[i].start, clips[i - 1].end);
      expect(clips[i].speechStart, greaterThan(clips[i - 1].speechEnd));
    }
  });

  // Rutas grabadas enteras y mezcladas (tools/audio/escena).
  for (final (key, name) in [
    ('faroles', 'A la luz de los faroles'),
    ('cronica-negra', 'Crónica negra'),
    ('angel-custodio', 'Tras el ángel custodio'),
    ('tesoros-y-enigmas', 'Tesoros y enigmas'),
    ('calles-con-leyenda', 'Calles con nombre de leyenda'),
    ('pilot-r1', 'Lo que se cuenta y lo que se sabe'),
    ('mision-malmuerta', 'Misión Malmuerta'),
    ('mayo', 'Mayo: cruces, patios y feria'),
    ('navidad', 'Córdoba en Navidad'),
    ('guardianes-del-puente', 'Guardianes del puente'),
    ('manos', 'Manos de Córdoba'),
    ('corduba-qurtuba', 'De Corduba a Qurtuba'),
    ('qurtuba', 'Qurtuba, capital omeya'),
    ('ciudad-1236', 'La ciudad después de 1236'),
    ('lo-que-ya-no-esta', 'Lo que ya no está'),
    ('rio-y-molinos', 'El río y sus molinos'),
    ('historias-de-amor', 'Historias de amor'),
    ('poetas', 'Poetas en la calle'),
    ('sabios', 'Los sabios de Córdoba'),
  ]) {
    wholeRoute(key, name);
  }
  // Granada: grabadas antes de que la ciudad se active.
  for (final (key, name) in [
    ('mano-y-llave', 'La mano y la llave'),
    ('libros-de-plomo', 'Los libros de plomo'),
    ('tres-favores', 'Tres favores en el Realejo'),
    ('orejas-y-fuego', 'Orejas, cuchillos y fuego'),
    ('mision-mano-y-llave', 'Misión: la mano y la llave'),
    ('noches-del-albaicin', 'Noches del Albaicín'),
    ('fiestas-de-invierno', 'Fiestas de invierno'),
  ]) {
    wholeRoute(key, name, city: 'granada');
  }
}

/// Una ruta grabada entera y mezclada: cada párrafo tiene su trozo, en orden,
/// con aire antes y después de la voz.
void wholeRoute(String key, String name, {String city = 'cordoba'}) {
  test('«$name» está grabada entera y cuadra con sus guiones', () {
    final route = loadRealRoute(key, city);
    final dir = '../content/cities/$city/$key/audio';
    final m = jsonDecode(File('$dir/manifest.json').readAsStringSync()) as Map<String, Object?>;
    final prefix = 'assets/content/audio/$key--';
    final r = Recordings.fromManifest(
      m,
      route,
      asset: (file) => '$prefix$file',
      available: {
        for (final f in Directory(dir).listSync().whereType<File>())
          '$prefix${f.uri.pathSegments.last}',
      },
    );
    expect(r.skipped, isEmpty, reason: 'toda la ruta está grabada');
    expect(r.complete, isTrue);
    // En orden, como suena: si un párrafo está grabado en más de un bloque
    // («Hasta aquí, la escena.»), se elige el del bloque en curso.
    RecordedClip? last;
    for (final MapEntry(key: id, value: paragraphs) in Recordings.blocksOf(route).entries) {
      final clips = [for (final p in paragraphs) last = r.find(p, after: last)!.clip];
      expect({for (final c in clips) c.asset}, {'$prefix$id.mp3'});
      expect(clips.first.start, Duration.zero);
      for (var i = 1; i < clips.length; i++) {
        expect(clips[i].start, clips[i - 1].end);
        expect(clips[i].start, greaterThan(clips[i - 1].speechEnd));
        expect(clips[i].start, lessThan(clips[i].speechStart));
      }
      // Hay aire antes de la voz y después: el sonido entra y sale.
      expect(clips.first.speechStart, greaterThan(const Duration(seconds: 1)));
      expect(clips.last.end - clips.last.speechEnd, greaterThan(const Duration(seconds: 1)));
    }
  });
}

class _MuteNarrator extends FakeNarrator {
  @override
  Future<bool> init() async => false;
}
