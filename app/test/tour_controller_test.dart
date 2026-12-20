import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/models.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/services/feedback.dart';
import 'package:ruta_app/core/services/location.dart';
import 'package:ruta_app/core/services/narrator.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/features/route_player/tour_controller.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'content_test.dart' show loadRealRoute;

class FakeNarrator implements Narrator {
  FakeNarrator({this.autoComplete = true, this.ownPauses = false});

  bool autoComplete;

  /// Simula una grabación que ya trae sus pausas.
  bool ownPauses;
  final spoken = <String>[];
  Completer<bool>? _pending;
  void Function(int)? progress;
  int stops = 0;

  @override
  Future<bool> init() async => true;

  @override
  Future<bool> speak(String text, {void Function(int offset)? onProgress}) {
    spoken.add(text);
    progress = onProgress;
    if (autoComplete) return Future.value(true);
    _pending?.complete(false);
    return (_pending = Completer<bool>()).future;
  }

  void finishCurrent() {
    final p = _pending;
    _pending = null;
    p?.complete(true);
  }

  @override
  bool hasOwnPauses(String text) => ownPauses;

  @override
  Future<void> stop() async {
    stops++;
    final p = _pending;
    _pending = null;
    p?.complete(false);
  }
}

class FakeLocation implements LocationSource {
  FakeLocation({this.access = LocationAccess.granted, this.afterAsking});

  final controller = StreamController<GpsReading>.broadcast();

  /// Estado del permiso que ve la app.
  LocationAccess access;

  /// Lo que contesta la persona si se le pregunta (por defecto, que sí).
  LocationAccess? afterAsking;
  int asked = 0;
  final opened = <LocationAccess>[];

  @override
  Future<LocationAccess> checkPermission() async => access;

  @override
  Future<LocationAccess> ensurePermission() async {
    if (access == LocationAccess.denied) {
      asked++;
      access = afterAsking ?? LocationAccess.granted;
    }
    return access;
  }

  @override
  Future<void> openSettings(LocationAccess access) async => opened.add(access);

  @override
  Stream<GpsReading> readings() => controller.stream;

  /// Lo que contestan [roughPosition] y [currentPosition] (por defecto, que
  /// no se sabe).
  GeoPoint? position;

  @override
  Future<GeoPoint?> roughPosition() async => position;

  @override
  Future<GeoPoint?> currentPosition() async => position;
}

class FakeFeedback implements TourFeedback {
  int approachingCount = 0;
  int arrivedCount = 0;

  @override
  void approaching() => approachingCount++;

  @override
  void arrived() => arrivedCount++;
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  final route = loadRealRoute();
  final t0 = DateTime.utc(2026, 12, 6, 18);
  late DateTime now;
  late FakeNarrator narrator;
  late FakeLocation location;
  late MemoryStorage storage;
  late FakeFeedback feedback;

  TourController make({
    StopPlaces places = StopPlaces.empty,
    bool autoStart = false,
    RouteContent? content,
    String? city,
  }) => TourController(
    route: content ?? route,
    narrator: narrator,
    location: location,
    storage: storage,
    feedback: feedback,
    places: places,
    city: city,
    autoStart: autoStart,
    clock: () => now,
    paragraphGap: Duration.zero,
    segmentGap: Duration.zero,
  );

  GpsReading at(GeoPoint p, {double accuracy = 5}) =>
      GpsReading(LocationFix(position: p, accuracy: accuracy, timestamp: now));

  setUp(() {
    now = t0;
    narrator = FakeNarrator();
    location = FakeLocation();
    storage = MemoryStorage();
    feedback = FakeFeedback();
  });

  test('entre párrafos grabados no se añade silencio; con la voz del móvil, sí', () async {
    TourController withGaps() => TourController(
      route: route,
      narrator: narrator,
      location: location,
      storage: storage,
      feedback: feedback,
      clock: () => now,
      paragraphGap: const Duration(seconds: 30),
      segmentGap: const Duration(seconds: 30),
    );
    final intro = [for (final s in route.intro.segments) ...s.paragraphs];
    expect(intro.length, greaterThan(1));

    // Grabación: la presentación entera suena seguida.
    narrator = FakeNarrator(ownPauses: true);
    final recorded = withGaps();
    await recorded.start();
    await settle();
    expect(narrator.spoken, intro);
    recorded.dispose();

    // Voz del móvil: tras el primer párrafo espera el silencio.
    narrator = FakeNarrator();
    final device = withGaps();
    await device.start();
    await settle();
    expect(narrator.spoken, [intro.first]);
    device.dispose();
  });

  test('recorrido a mano: presentación, paradas, sin la opcional y cierre', () async {
    final c = make();
    await c.start();
    await settle();
    expect(narrator.spoken.first, startsWith('Hay en Córdoba una torre'));
    expect(c.phase, TourPhase.walking);
    expect(c.targetStop.title, 'Torre de la Malmuerta');

    // En la torre: empieza la parada y no se guarda dónde estaba el móvil.
    const torre = GeoPoint(37.8890, -4.7740);
    location.controller.add(at(torre));
    await settle();
    final notices = <String>[];
    final sub = c.notices.listen(notices.add);
    await c.iAmHere();
    await settle();
    expect(storage.points, isEmpty);
    expect(notices, isEmpty);
    expect(narrator.spoken, contains(startsWith('Mírala bien')));
    expect(c.phase, TourPhase.walking);
    expect(c.targetIndex, 1);

    // Lejos de la parada (probando la ruta desde casa) también empieza.
    location.controller.add(at(const GeoPoint(37.8700, -4.7900)));
    await settle();
    await c.iAmHere();
    await settle();
    expect(storage.points, isEmpty);
    expect(c.targetIndex, 2);

    await c.iAmHere();
    await settle();
    expect(c.phase, TourPhase.askOptional);

    c.chooseOptional(false);
    await settle();
    expect(c.phase, TourPhase.finished);
    expect(narrator.spoken.last, contains('¿esto se cuenta, o se sabe?'));
    expect(narrator.spoken.join(' '), isNot(contains('Cervantes metió')));
    expect(storage.stamps.keys, [
      'pilot-r1/01-torre-de-la-malmuerta',
      'pilot-r1/02-plaza-de-capuchinos',
      'pilot-r1/03-cuesta-del-bailio',
    ]);
    await sub.cancel();
    c.dispose();
  });

  test('con la parada opcional, el cierre es la versión larga', () async {
    final c = make();
    await c.start();
    await settle();
    for (var i = 0; i < 3; i++) {
      await c.iAmHere();
      await settle();
    }
    c.chooseOptional(true);
    expect(c.phase, TourPhase.walking);
    expect(c.targetStop.title, 'Plaza del Potro');
    await c.iAmHere();
    await settle();
    expect(c.phase, TourPhase.finished);
    expect(narrator.spoken.join(' '), contains('Cervantes metió en su novela'));
    expect(storage.stamps, hasLength(4));
    c.dispose();
  });

  group('llegadas con el punto aproximado de places.json', () {
    const torreId = 'pilot-r1/01-torre-de-la-malmuerta';
    const capuchinosId = 'pilot-r1/02-plaza-de-capuchinos';
    const torre = GeoPoint(37.8890, -4.7740);
    const capuchinos = GeoPoint(37.8855, -4.7760);

    Future<void> walk(GeoPoint p, List<(double, int)> steps, {int from = 0}) async {
      for (final (meters, seconds) in steps) {
        now = t0.add(Duration(seconds: from + seconds));
        location.controller.add(at(p.offset(meters, 200)));
        await settle();
      }
    }

    test('avisa al acercarse, pregunta al llegar y empieza sin guardar la posición', () async {
      final c = make(places: StopPlaces({torreId: torre, capuchinosId: capuchinos}));
      await c.start();
      await settle();
      expect(c.phase, TourPhase.walking);
      expect(c.hasPlace(torreId), isTrue);
      final notices = <String>[];
      final sub = c.notices.listen(notices.add);

      await walk(torre, [(400, 0)]);
      expect(c.distanceToTarget, closeTo(400, 5), reason: 'mide con el punto aproximado');
      await walk(torre, [(140, 60), (45, 100), (40, 102)]);
      expect(feedback.approachingCount, 1);
      expect(feedback.arrivedCount, 1);
      expect(c.phase, TourPhase.arrived, reason: 'pregunta: nunca empieza sola');
      expect(narrator.spoken.last, 'Estás cerca: Torre de la Malmuerta.');

      await c.confirmArrival();
      await settle();
      expect(storage.points, isEmpty);
      expect(notices, isEmpty);
      expect(narrator.spoken, contains(startsWith('Mírala bien')));
      expect(c.targetIndex, 1);
      expect(c.phase, TourPhase.walking);

      // La segunda parada también avisa. «Todavía no» y luego «Ya estoy aquí».
      await walk(capuchinos, [(30, 0), (25, 2)], from: 300);
      expect(c.phase, TourPhase.arrived);
      c.notYet();
      expect(c.phase, TourPhase.walking);
      await c.iAmHere();
      await settle();
      expect(storage.points, isEmpty);
      expect(c.targetIndex, 2);
      await sub.cancel();
      c.dispose();
    });

    test('lejos del punto aproximado no pregunta; con «near» el radio es mayor', () async {
      final c = make(places: StopPlaces({torreId: torre}, near: {torreId}));
      await c.start();
      await settle();
      await walk(torre, [(120, 0), (100, 2), (100, 12)]);
      expect(c.phase, TourPhase.walking);
      await walk(torre, [(70, 20), (65, 22)]);
      expect(c.phase, TourPhase.arrived, reason: 'radio de 80 m con un lugar cercano');
      c.dispose();
    });

    test('un punto guardado por una versión anterior no se usa', () async {
      const casa = GeoPoint(37.8910, -4.7700); // a unos 400 m de la torre
      storage.points[torreId] = casa;
      final c = make(places: StopPlaces({torreId: torre}));
      await c.start();
      await settle();
      await walk(casa, [(5, 0), (4, 2), (4, 12)]);
      expect(c.phase, TourPhase.walking, reason: 'ese punto puede no ser el lugar');
      await walk(torre, [(5, 30), (4, 32)]);
      expect(c.phase, TourPhase.arrived);
      c.dispose();
    });
  });

  group('cromos del álbum: en color solo si se escucha allí', () {
    const torreId = 'pilot-r1/01-torre-de-la-malmuerta';
    const torre = GeoPoint(37.8890, -4.7740);

    Future<void> walk(GeoPoint p, List<(double, int)> steps, {int from = 0, double acc = 5}) async {
      for (final (meters, seconds) in steps) {
        now = t0.add(Duration(seconds: from + seconds));
        location.controller.add(at(p.offset(meters, 200), accuracy: acc));
        await settle();
      }
    }

    test('el GPS detecta la llegada: sello y cromo en color, sin la posición', () async {
      final c = make(places: StopPlaces({torreId: torre}), autoStart: true);
      await c.start();
      await settle();
      await walk(torre, [(400, 0), (140, 60), (45, 100), (40, 102)]);
      expect(storage.stamps.keys, contains(torreId));
      expect(storage.cromos.keys, [torreId]);
      expect(storage.cromos[torreId], now, reason: 'solo la parada y la fecha');
      expect(storage.points, isEmpty);
      c.dispose();
    });

    test('«Ya estoy aquí» lejos de la parada: sello, pero el cromo queda a lápiz', () async {
      final c = make(places: StopPlaces({torreId: torre}), autoStart: true);
      await c.start();
      await settle();
      await walk(torre, [(900, 0), (900, 10)]); // en casa
      await c.iAmHere();
      await walk(torre, [(900, 20)]);
      await settle();
      expect(storage.stamps.keys, contains(torreId));
      expect(storage.cromos, isEmpty);
      c.dispose();
    });

    test('sin ubicación no hay cromo en color', () async {
      location.access = LocationAccess.deniedForever;
      final c = make(places: StopPlaces({torreId: torre}));
      await c.start();
      await settle();
      await c.iAmHere();
      await settle();
      expect(storage.stamps.keys, contains(torreId));
      expect(storage.cromos, isEmpty);
      c.dispose();
    });

    test(
      'pista manual con «Ya estoy aquí» estando allí: en color; con mala precisión, no',
      () async {
        final game = loadRealRoute('mision-malmuerta');
        final first = game.stops.first, second = game.stops[1];
        final c = make(
          content: game,
          places: StopPlaces({first.id: torre, second.id: torre.offset(60, 90)}),
          autoStart: true,
        );
        await c.start();
        await settle();
        await walk(torre, [(10, 0)]);
        await c.iAmHere();
        await walk(torre, [(12, 5)]);
        expect(c.onSite, contains(first.id));
        // La segunda: se pulsa «Ya estoy aquí», pero el GPS solo da lecturas
        // de 120 m de error: no se sabe si se está allí.
        for (var i = 0; i < 20 && c.targetIndex == 0; i++) {
          await settle();
        }
        await c.iAmHere();
        await walk(torre.offset(60, 90), [(5, 40)], acc: 120);
        for (var i = 0; i < 40 && c.targetIndex < 2; i++) {
          await settle();
        }
        expect(storage.cromos.keys, contains(first.id));
        expect(storage.cromos.keys, isNot(contains(second.id)));
        expect(storage.stamps.keys, containsAll([first.id, second.id]));
        c.dispose();
      },
    );
  });

  group('paradas que empiezan solas al llegar (ajuste por defecto de la app)', () {
    const torreId = 'pilot-r1/01-torre-de-la-malmuerta';
    const torre = GeoPoint(37.8890, -4.7740);

    Future<void> walk(GeoPoint p, List<(double, int)> steps, {int from = 0}) async {
      for (final (meters, seconds) in steps) {
        now = t0.add(Duration(seconds: from + seconds));
        location.controller.add(at(p.offset(meters, 200)));
        await settle();
      }
    }

    test('con el punto aproximado, vibra y la parada suena sin preguntar', () async {
      final c = make(places: StopPlaces({torreId: torre}), autoStart: true);
      await c.start();
      await settle();
      expect(c.arrivalModeOf(torreId), ActivationMode.automatic);
      await walk(torre, [(400, 0), (140, 60), (45, 100), (40, 102)]);
      expect(feedback.approachingCount, 1);
      expect(feedback.arrivedCount, 1);
      expect(narrator.spoken, isNot(contains(startsWith('Estás cerca'))));
      expect(narrator.spoken, contains(startsWith('Mírala bien')), reason: 'empieza sola');
      expect(storage.stamps.keys, contains(torreId));
      expect(c.targetIndex, 1);
      expect(storage.points, isEmpty, reason: 'no se guarda la posición');
      c.dispose();
    });

    test('las pistas manuales de un juego esperan a «Ya estoy aquí»', () async {
      final game = loadRealRoute('mision-malmuerta');
      final first = game.stops.first;
      expect(first.mode, ActivationMode.manual);
      final c = make(content: game, places: StopPlaces({first.id: torre}), autoStart: true);
      await c.start();
      await settle();
      expect(c.arrivalModeOf(first.id), ActivationMode.manual);
      await walk(torre, [(10, 0), (5, 2), (4, 12), (4, 30)]);
      expect(c.phase, TourPhase.walking, reason: 'no empieza sola');
      await c.iAmHere();
      await settle();
      expect(storage.stamps.keys, contains(first.id));
      c.dispose();
    });

    test('«Mapa» abre la pista por su punto, no buscando su título', () async {
      final opened = <Uri>[];
      final original = openExternal;
      openExternal = (uri) async {
        opened.add(uri);
        return true;
      };
      addTearDown(() => openExternal = original);
      final game = loadRealRoute('mision-malmuerta');
      final first = game.stops.first;
      final c = make(content: game, places: StopPlaces({first.id: torre}), city: 'Córdoba');
      await c.openInMapsApp(first);
      expect(opened.single.scheme, 'geo');
      expect(opened.single.path, '37.889,-4.774', reason: 'el punto de la parada');
      expect(opened.single.queryParameters['q'], '37.889,-4.774(${first.title}, Córdoba)');

      // Sin punto, busca el nombre en la ciudad de la ruta, no en otra.
      final g = make(content: game, city: 'Granada');
      await g.openInMapsApp(first);
      expect(opened.last.queryParameters['q'], '${first.title}, Granada');
      c.dispose();
      g.dispose();
    });

    test('al empezar no vuelve a preguntar; «Dar permiso» pregunta una vez', () async {
      location = FakeLocation(access: LocationAccess.denied);
      final c = make(places: StopPlaces({torreId: torre}), autoStart: true);
      await c.start();
      await settle();
      expect(c.locationAccess, LocationAccess.denied);
      expect(location.asked, 0, reason: 'ya se preguntó en «Antes de empezar»');

      await c.retryLocation();
      expect(location.asked, 1);
      expect(c.locationAccess, LocationAccess.granted);
      await walk(torre, [(300, 0)]);
      expect(c.distanceToTarget, closeTo(300, 5), reason: 'ya llegan posiciones');
      c.dispose();
    });

    test('bloqueado: abre los ajustes y, al volver con permiso, sigue', () async {
      location = FakeLocation(access: LocationAccess.deniedForever);
      final c = make(places: StopPlaces({torreId: torre}), autoStart: true);
      await c.start();
      await settle();
      await c.openLocationSettings();
      expect(location.opened, [LocationAccess.deniedForever]);

      location.access = LocationAccess.granted; // lo activa en los ajustes
      await c.retryLocation(ask: false);
      expect(location.asked, 0);
      expect(c.locationAccess, LocationAccess.granted);
      c.dispose();
    });
  });

  test('una llegada durante la presentación espera a que termine', () async {
    const torre = GeoPoint(37.8890, -4.7740);
    narrator.autoComplete = false;
    final c = make(places: StopPlaces({'pilot-r1/01-torre-de-la-malmuerta': torre}));
    await c.start();
    await settle();
    expect(c.phase, TourPhase.intro);

    for (final s in [0, 2]) {
      now = t0.add(Duration(seconds: s));
      location.controller.add(at(torre));
      await settle();
    }
    expect(c.phase, TourPhase.intro, reason: 'no interrumpe la presentación');

    // Termina la presentación (5 párrafos).
    for (var i = 0; i < 5; i++) {
      narrator.finishCurrent();
      await settle();
    }
    expect(c.phase, TourPhase.arrived);
    c.dispose();
  });

  test('pausa y continúa desde la palabra en la que se quedó', () async {
    narrator.autoComplete = false;
    final c = make();
    await c.start();
    await settle();
    final first = narrator.spoken.single;
    narrator.progress!(10);
    c.pause();
    expect(c.isPlaying, isFalse);
    expect(c.charOffset, 10);
    c.play();
    await settle();
    expect(narrator.spoken.last, first.substring(10));
    expect(c.elapsedWords, greaterThan(0));
    c.dispose();
  });

  test('parada anterior: vuelve sin terminar la ruta y sigue desde ahí', () async {
    final c = make();
    await c.start();
    await settle();
    // Camino de la primera parada: lo anterior es la presentación.
    expect(c.phase, TourPhase.walking);
    expect(c.previousStop, same(route.intro));
    // Primera parada escuchada; camino de la segunda.
    await c.iAmHere();
    await settle();
    expect(c.targetStop.title, startsWith('Plaza de Capuchinos'));
    expect(c.previousStop!.title, 'Torre de la Malmuerta');

    // Se salta la segunda y se vuelve a ella desde el camino de la tercera.
    c.skipStop();
    expect(c.targetStop.title, startsWith('Cuesta del Bail'));
    expect(c.previousStop!.title, startsWith('Plaza de Capuchinos'));
    final before = narrator.spoken.length;
    c.goToPreviousStop();
    await settle();
    expect(narrator.spoken.skip(before).join(' '), isNot(isEmpty));
    expect(c.completed, contains('pilot-r1/02-plaza-de-capuchinos'));
    // Al acabarla, sigue el camino hacia la tercera.
    expect(c.phase, TourPhase.walking);
    expect(c.targetStop.title, startsWith('Cuesta del Bail'));

    // En la pregunta de la opcional, «anterior» es la última hecha.
    await c.iAmHere();
    await settle();
    expect(c.phase, TourPhase.askOptional);
    expect(c.previousStop!.title, startsWith('Cuesta del Bail'));

    // Al terminar también se puede volver; luego se cierra otra vez.
    c.chooseOptional(false);
    await settle();
    expect(c.phase, TourPhase.finished);
    expect(c.canGoBack, isTrue);
    c.goToPreviousStop();
    await settle();
    expect(c.phase, TourPhase.askOptional);
    expect(storage.stamps, hasLength(3));
    c.dispose();
  });

  test('parada anterior a mitad de una parada y vuelta a la presentación', () async {
    narrator.autoComplete = false;
    final c = make();
    await c.start();
    await settle();
    expect(c.canGoBack, isFalse);
    c.nextPart();
    await c.iAmHere();
    await settle();
    expect(c.phase, TourPhase.atStop);
    expect(c.previousStop, same(route.intro));
    c.goToPreviousStop();
    await settle();
    expect(c.phase, TourPhase.intro);
    expect(c.segmentIndex, 0);
    expect(narrator.spoken.last, startsWith('Hay en Córdoba una torre'));
    expect(storage.stamps, isEmpty);
    c.dispose();
  });

  test('siguiente parte y parte anterior', () async {
    narrator.autoComplete = false;
    final c = make();
    await c.start();
    await settle();
    // Presentación terminada a mano: se pasa al tramo.
    c.nextPart();
    expect(c.phase, TourPhase.walking);
    await c.iAmHere();
    await settle();
    expect(c.currentSegment!.id, '1.1');
    c.nextPart();
    await settle();
    expect(c.currentSegment!.id, '1.2');
    expect(narrator.spoken.last, startsWith('Cuenta la leyenda que en el barrio de Santa Marina'));
    narrator.progress!(5);
    c.previousPart();
    expect(c.currentSegment!.id, '1.2');
    c.previousPart();
    expect(c.currentSegment!.id, '1.1');
    c.dispose();
  });
}
