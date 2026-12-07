import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/models.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/content/recordings.dart';
import 'package:ruta_app/core/routing/custom_route.dart';
import 'package:ruta_app/core/routing/route_builder.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/features/route_player/tour_controller.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeFeedback, FakeLocation, FakeNarrator, settle;

/// Grabaciones reales de una ruta, como las carga la app.
Recordings loadRealRecordings(String key, RouteContent route) {
  final file = File('../content/cities/cordoba/$key/audio/manifest.json');
  if (!file.existsSync()) return Recordings.empty;
  final m = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  final prefix = 'assets/content/audio/$key--';
  return Recordings.fromManifest(
    m,
    route,
    asset: (f) => '$prefix$f',
    available: {for (final b in m['blocks'] as List? ?? const []) '$prefix${(b as Map)['file']}'},
  );
}

final _catalog = loadRealCatalog();
final _places = StopPlaces.parse(
  jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
      as Map<String, Object?>,
);

/// Las historias de Córdoba, como las arma AppState.candidates.
final List<Candidate> realCandidates = [
  for (final e in _catalog.playable)
    if (_catalog.loaded['cordoba']!.routes.any((r) => r.id == e.id))
      () {
        final content = loadRealRoute(e.scripts!);
        final rec = loadRealRecordings(e.scripts!, content);
        return Candidate(
          content: content,
          title: e.title,
          topicId: e.topic.id,
          topicName: e.topic.name,
          paragraphTime: (p) =>
              rec.durationOf(p) ??
              Duration(milliseconds: (countWords(p) * 60000 / 150).round() + 450),
        );
      }(),
];

void main() {
  final builder = RouteBuilder(candidates: realCandidates, places: _places);
  final topics = {for (final c in realCandidates) c.topicId};

  test('cada parada que se puede recorrer tiene su punto en places.json', () {
    final missing = [
      for (final c in realCandidates)
        for (final s in c.content.stops)
          if (_places.of(s.id) == null) s.id,
    ];
    expect(missing, isEmpty);
    expect(builder.candidates, hasLength(realCandidates.length));
    expect(realCandidates.length, greaterThanOrEqualTo(20));
  });

  test('los puntos caen en Córdoba', () {
    for (final c in realCandidates) {
      for (final s in c.content.stops) {
        final p = _places.of(s.id)!;
        expect(p.latitude, inInclusiveRange(37.80, 37.93), reason: s.id);
        expect(p.longitude, inInclusiveRange(-4.92, -4.70), reason: s.id);
      }
    }
  });

  test('Medina Azahara no se encadena andando', () {
    final qurtuba = realCandidates.firstWhere((c) => c.key == 'qurtuba');
    expect(builder.walkable(qurtuba), isFalse);
    final walkable = realCandidates.where(builder.walkable).map((c) => c.key);
    expect(walkable.length, realCandidates.length - 1);
    for (final minutes in [45, 60, 90, 120]) {
      final p = builder.build(RouteRequest(topics: const {}, minutes: minutes));
      expect(p.chapters.map((c) => c.source.key), isNot(contains('qurtuba')));
    }
  });

  group('cabe en el tiempo pedido', () {
    for (final minutes in [45, 60, 90, 120]) {
      for (final topic in [null, ...topics]) {
        test('${topic ?? 'sorpréndeme'}, $minutes min', () {
          final r = RouteRequest(topics: {?topic}, minutes: minutes);
          final p = builder.build(r);
          if (topic == 'qurtuba') return;
          expect(p.isEmpty, isFalse);
          final keys = p.chapters.map((c) => c.source.key).toList();
          expect(keys.toSet(), hasLength(keys.length), reason: 'sin repetir historias');
          expect(p.total, builder.timeOf(p.chapters, r));
          final tooLong = p.notes.any((n) => n.startsWith('Ninguna historia cabe'));
          if (tooLong) {
            expect(p.chapters, hasLength(1));
          } else {
            expect(p.total, lessThanOrEqualTo(Duration(minutes: minutes) + RouteBuilder.slack));
          }
          for (final c in p.chapters) {
            if (topic == null) {
              expect(RouteBuilder.notInSurprise, isNot(contains(c.source.topicId)));
            } else {
              expect(c.source.topicId, topic);
            }
          }
          expect(p.notes, isNotEmpty);
        });
      }
    }
  });

  test('con más tiempo, más historias', () {
    final short = builder.build(const RouteRequest(topics: {}, minutes: 45));
    final long = builder.build(const RouteRequest(topics: {}, minutes: 120));
    expect(long.chapters.length, greaterThan(short.chapters.length));
    expect(long.total, greaterThan(short.total));
  });

  test('ir más despacio cuesta más tiempo', () {
    final seq = builder.build(const RouteRequest(topics: {}, minutes: 90)).chapters;
    Duration at(Pace pace) =>
        builder.timeOf(seq, RouteRequest(topics: const {}, minutes: 90, pace: pace));
    expect(at(Pace.calm), greaterThan(at(Pace.normal)));
    expect(at(Pace.normal), greaterThan(at(Pace.brisk)));
  });

  test('quitar y añadir historias', () {
    const r = RouteRequest(topics: {}, minutes: 60);
    final first = builder.build(r);
    final removed = first.chapters.first.source.key;
    final without = builder.build(r.copyWith(avoid: {removed}));
    expect(without.chapters.map((c) => c.source.key), isNot(contains(removed)));
    expect(without.notes, isNotEmpty);

    // Una que no está en la propuesta, de otra temática y fuera de «sorpréndeme».
    final extra = realCandidates.firstWhere(
      (c) => c.topicId == 'en-familia' && builder.walkable(c),
    );
    final withExtra = builder.build(
      r.copyWith(must: [...first.chapters.map((c) => c.source.key), extra.key]),
    );
    final keys = withExtra.chapters.map((c) => c.source.key);
    expect(keys, containsAll([...first.chapters.map((c) => c.source.key), extra.key]));
    expect(withExtra.notes.any((n) => n.contains('añadiste')), isTrue);
  });

  test('desde un punto de partida, cuenta el camino hasta la primera parada', () {
    final mezquita = _places.of('corduba-qurtuba/02-mezquita-catedral')!;
    final r = RouteRequest(
      topics: const {},
      minutes: 60,
      start: mezquita,
      startLabel: 'la Mezquita',
    );
    final p = builder.build(r);
    expect(p.startMeters, isNotNull);
    expect(p.notes.any((n) => n.startsWith('Empieza a ') && n.endsWith('de la Mezquita.')), isTrue);
    final far = RouteRequest(
      topics: const {},
      minutes: 60,
      start: const GeoPoint(37.8925, -4.7900),
      startLabel: 'lejos',
    );
    final p2 = builder.build(far);
    expect(p2.total, builder.timeOf(p2.chapters, far));
    expect(p2.total, lessThanOrEqualTo(const Duration(minutes: 65)));
  });

  test('prefiere las historias que aún no se han escuchado', () {
    const r = RouteRequest(topics: {}, minutes: 45);
    final before = builder.build(r);
    final heard = {
      for (final c in before.chapters)
        for (final s in c.source.content.stops) s.id,
    };
    final after = RouteBuilder(candidates: realCandidates, places: _places, heard: heard).build(r);
    final again = after.chapters
        .map((c) => c.source.key)
        .toSet()
        .intersection(before.chapters.map((c) => c.source.key).toSet());
    expect(again, isEmpty);
    expect(after.notes, contains('Van primero las historias que aún no has escuchado.'));

    // Si ya se han escuchado todas, se repiten y lo dice.
    final everything = {
      for (final c in realCandidates)
        for (final s in c.content.stops) s.id,
    };
    final all = RouteBuilder(
      candidates: realCandidates,
      places: _places,
      heard: everything,
    ).build(r);
    expect(all.isEmpty, isFalse);
    expect(all.notes.any((n) => n.endsWith('escuchado: no cabía ninguna historia nueva.')), isTrue);
  });

  test('una temática sin historias que encajen lo dice', () {
    final all = realCandidates.where((c) => c.topicId == 'misterio').map((c) => c.key).toSet();
    final p = builder.build(RouteRequest(topics: const {'misterio'}, minutes: 60, avoid: all));
    expect(p.isEmpty, isTrue);
    expect(p.notes.single, 'Has quitado todas las historias de esta temática.');
  });

  group('ruta montada', () {
    final p = builder.build(const RouteRequest(topics: {}, minutes: 120));
    final route = composeRoute(
      p.chapters,
      key: 'a-medida-prueba',
      title: 'Ruta sorpresa',
      walkNote: (c) => 'Empieza otra historia: «${c.source.title}».',
    );

    test('conserva las paradas, en orden y numeradas', () {
      expect(p.chapters.length, greaterThanOrEqualTo(2));
      expect(route.stops.map((s) => s.id), [
        for (final c in p.chapters) ...c.stops.map((s) => s.id),
      ]);
      expect(route.stops.map((s) => s.number), [for (var i = 1; i <= route.stops.length; i++) i]);
      expect(route.stops.every((s) => !s.optional), isTrue);
      expect(route.stops.every((s) => !s.title.contains('(opcional)')), isTrue);
      expect(route.mainStops, hasLength(route.stops.length));
    });

    test('cada historia suena con su presentación y su cierre', () {
      expect(route.intro.segments, p.chapters.first.source.content.intro.segments);
      var i = 0;
      for (var ci = 0; ci < p.chapters.length; ci++) {
        final c = p.chapters[ci];
        final first = route.stops[i];
        final last = route.stops[i + c.stops.length - 1];
        if (ci > 0) {
          expect(
            first.segments.take(c.source.content.intro.segments.length).toList(),
            c.source.content.intro.segments,
          );
          expect(first.walkNote, 'Empieza otra historia: «${c.source.title}».');
        }
        if (ci < p.chapters.length - 1) {
          expect(last.segments.last, c.closing);
        } else {
          expect(route.closingFull, c.closing);
          expect(route.closingShort, c.closing);
        }
        i += c.stops.length;
      }
    });
  });

  test('el reproductor recorre una ruta montada de principio a fin', () async {
    Chapter of(String key) => Chapter(realCandidates.firstWhere((c) => c.key == key));
    final chapters = [of('tabernas'), of('pilot-r1')];
    final route = composeRoute(chapters, key: 'a-medida-prueba', title: 'Prueba');
    final narrator = FakeNarrator();
    final storage = MemoryStorage();
    final c = TourController(
      route: route,
      narrator: narrator,
      location: FakeLocation(),
      storage: storage,
      feedback: FakeFeedback(),
      clock: () => DateTime.utc(2026, 12, 6, 18),
      paragraphGap: Duration.zero,
      segmentGap: Duration.zero,
    );
    await c.start();
    await settle();
    for (var i = 0; i < route.stops.length; i++) {
      expect(c.targetStop.id, route.stops[i].id);
      await c.iAmHere();
      await settle();
    }
    expect(c.phase, TourPhase.finished);
    expect(storage.stamps.keys, unorderedEquals(route.stops.map((s) => s.id)));
    final spoken = narrator.spoken.join('\n');
    final second = chapters[1].source.content;
    expect(spoken, contains(second.intro.segments.first.paragraphs.first));
    expect(spoken, contains(chapters[0].closing.paragraphs.last));
    expect(spoken, contains(second.closingShort.paragraphs.last));
    c.dispose();
  });

  test('una ruta guardada se lee igual', () {
    final saved = SavedRoute(
      id: '1',
      title: 'Ruta de Misterio',
      created: DateTime(2026, 12, 6, 18, 30),
      chapters: const [(route: 'faroles', optional: true), (route: 'tabernas', optional: false)],
      minutes: 90,
      pace: Pace.calm,
    );
    final back = SavedRoute.fromJson(
      jsonDecode(jsonEncode(saved.toJson())) as Map<String, Object?>,
    );
    expect(back.toJson(), saved.toJson());
    expect(back.chapters, saved.chapters);
    expect(back.pace, Pace.calm);
    expect(back.start, isNull, reason: 'las guardadas antes de la 0.9.1 no tienen salida');

    final withStart = SavedRoute(
      id: '2',
      title: 'Ruta de Misterio',
      created: DateTime(2026, 12, 7),
      chapters: const [(route: 'faroles', optional: false)],
      minutes: 60,
      pace: Pace.normal,
      start: const GeoPoint(37.8789, -4.7794),
      startLabel: 'la plaza del Potro',
    );
    final again = SavedRoute.fromJson(
      jsonDecode(jsonEncode(withStart.toJson())) as Map<String, Object?>,
    );
    expect(again.start, withStart.start);
    expect(again.startLabel, 'la plaza del Potro');
    expect(again.toJson(), withStart.toJson());
  });

  test('las grabaciones de varias historias se juntan', () {
    final a = realCandidates.firstWhere((c) => c.key == 'tabernas');
    final b = realCandidates.firstWhere((c) => c.key == 'pilot-r1');
    final ra = loadRealRecordings('tabernas', a.content);
    final rb = loadRealRecordings('pilot-r1', b.content);
    final merged = Recordings.merge([ra, rb]);
    expect(merged.clipCount, greaterThanOrEqualTo(ra.clipCount));
    final pa = a.content.stops.first.segments.first.paragraphs.first;
    final pb = b.content.stops.first.segments.first.paragraphs.first;
    expect(merged.durationOf(pa), ra.durationOf(pa));
    expect(merged.durationOf(pb), rb.durationOf(pb));
    expect(merged.complete, ra.complete && rb.complete);
    expect(Recordings.merge(const []).complete, isFalse);
  });
}
