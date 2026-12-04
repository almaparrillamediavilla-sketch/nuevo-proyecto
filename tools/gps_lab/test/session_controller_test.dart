import 'package:flutter_test/flutter_test.dart';
import 'package:gps_lab/src/services.dart';
import 'package:gps_lab/src/session_controller.dart';
import 'package:trigger_engine/testing.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'fakes.dart';

void main() {
  final t0 = DateTime.utc(2026, 5, 4, 9);
  // Tres puntos en línea recta, 150 m entre sí (coordenadas de ejemplo).
  const origin = GeoPoint(37.8790, -4.7790);
  final a = origin.offset(150, 90);
  final b = a.offset(150, 90);

  late FakeLocationSource location;
  late FakeBatterySource battery;
  late MemoryLabStorage storage;
  late SessionController controller;
  late DateTime now;
  late List<LabFeedback> feedback;

  setUp(() {
    location = FakeLocationSource();
    battery = FakeBatterySource();
    storage = MemoryLabStorage();
    now = t0;
    feedback = [];
    controller = SessionController(
      locationSource: location,
      batterySource: battery,
      storage: storage,
      clock: () => now,
    )..onFeedback = feedback.add;
  });

  tearDown(() async {
    await controller.stop();
    controller.dispose();
  });

  Future<void> walk(List<LocationFix> fixes) async {
    for (final f in fixes) {
      now = f.timestamp;
      location.emit(f);
      await Future<void>.delayed(Duration.zero);
    }
  }

  List<LocationFix> route() => syntheticWalk(
    [origin, a, b],
    start: t0,
    pauses: {1: const Duration(seconds: 20), 2: const Duration(seconds: 20)},
  );

  test('no graba sin puntos de prueba', () async {
    expect(await controller.start(), isFalse);
    expect(controller.errorMessage, contains('al menos un punto'));
    expect(storage.sinks, isEmpty);
  });

  test('no graba sin permiso de ubicación', () async {
    await controller.addStop(StopConfig(id: 'a', position: a));
    location.access = LocationAccess.deniedForever;
    expect(await controller.start(), isFalse);
    expect(controller.errorMessage, contains('Ajustes'));
    expect(controller.isRecording, isFalse);
  });

  test('graba la traza y activa las paradas en orden', () async {
    await controller.replaceStops([
      StopConfig(id: 'a', title: 'A', position: a),
      StopConfig(id: 'b', title: 'B', position: b),
    ]);
    expect(await controller.start(), isTrue);
    expect(location.requestedProfile, GpsProfile.precise);

    final fixes = route();
    await walk(fixes);
    await controller.stop();

    final sink = storage.sinks.single;
    expect(sink.closed, isTrue);
    expect(location.isListening, isFalse);
    expect(sink.records.first, isA<TraceMeta>());
    expect(sink.records.whereType<TraceFix>(), hasLength(fixes.length));
    expect(sink.records.whereType<TraceBattery>(), hasLength(2));

    final activated = sink.records
        .whereType<TraceLiveEvent>()
        .where((e) => e.event['type'] == 'activated')
        .map((e) => e.event['stopId'])
        .toList();
    expect(activated, ['a', 'b']);
    expect(feedback.where((f) => f == LabFeedback.activated), hasLength(2));
    expect(controller.totalFixes, fixes.length);
  });

  test('la traza grabada se puede reproducir con el CLI de análisis', () async {
    await controller.replaceStops([
      StopConfig(id: 'a', position: a),
      StopConfig(id: 'b', position: b),
    ]);
    await controller.start();
    final fixes = route();
    await walk(fixes.take(fixes.length ~/ 2).toList());
    controller.markHere('a');
    await walk(fixes.skip(fixes.length ~/ 2).toList());
    await controller.stop();

    final trace = Trace.parse(storage.sinks.single.encode());
    expect(trace.meta!.stops.map((s) => s.id), ['a', 'b']);
    expect(trace.markers.single.stopId, 'a');
    final report = replayTrace(trace);
    expect(report.detectedCount, 2);
    expect(report.duplicateActivations, 0);
  });

  test('parada con confirmación: espera y se completa al confirmar', () async {
    await controller.replaceStops([
      StopConfig(id: 'a', position: a, mode: ActivationMode.semiAutomatic),
    ]);
    await controller.start();
    await walk(
      syntheticWalk(
        [origin, a],
        start: t0,
        pauses: {1: const Duration(seconds: 15)},
      ),
    );
    expect(controller.statusOf('a'), StopStatus.awaitingConfirmation);
    expect(feedback, contains(LabFeedback.needsConfirmation));

    controller.confirm('a');
    expect(controller.statusOf('a'), StopStatus.completed);
  });

  test('marcadores, notas y errores de ubicación quedan registrados', () async {
    await controller.addStop(StopConfig(id: 'a', title: 'A', position: a));
    await controller.start();
    controller.markHere('a');
    controller.addNote('  calle estrecha  ');
    controller.addNote('   ');
    location.fail(Exception('sin satélites'));
    await Future<void>.delayed(Duration.zero);

    final sink = storage.sinks.single;
    expect(sink.records.whereType<TraceMarker>().single.stopId, 'a');
    expect(sink.records.whereType<TraceNote>().single.text, 'calle estrecha');
    expect(feedback, [LabFeedback.warning]);
    expect(controller.log.first.message, contains('sin satélites'));
  });

  test('no se pueden cambiar los puntos durante la grabación', () async {
    await controller.addStop(StopConfig(id: 'a', position: a));
    await controller.start();
    expect(
      () => controller.addStop(StopConfig(id: 'b', position: b)),
      throwsStateError,
    );
  });

  test('los puntos se guardan y se vuelven a cargar', () async {
    await controller.addStop(StopConfig(id: 'a', position: a));
    final other = SessionController(
      locationSource: location,
      batterySource: battery,
      storage: storage,
    );
    await other.loadStops();
    expect(other.stops.single.id, 'a');
    other.dispose();
  });

  group('utilidades', () {
    test('averagePosition pondera por precisión e ignora lecturas malas', () {
      LocationFix fix(GeoPoint p, double acc) =>
          LocationFix(position: p, accuracy: acc, timestamp: t0);
      final far = origin.offset(100, 0);
      final avg = averagePosition([
        fix(origin, 5),
        fix(origin.offset(10, 0), 10),
        fix(far, 80),
      ])!;
      // Peso 4:1 a favor de la lectura de 5 m → unos 2 m al norte.
      expect(avg.distanceTo(origin), closeTo(2, 0.2));
      expect(averagePosition([fix(far, 80)]), isNull);
    });

    test('parseStops y encodeStops son inversos', () {
      final stops = [
        StopConfig(
          id: 'p1',
          title: 'Puerta',
          position: a,
          arrivalRadius: 25,
          mode: ActivationMode.semiAutomatic,
        ),
      ];
      final back = parseStops(encodeStops(stops)).single;
      expect(back.id, 'p1');
      expect(back.title, 'Puerta');
      expect(back.position, a);
      expect(back.arrivalRadius, 25);
      expect(back.mode, ActivationMode.semiAutomatic);
      expect(() => parseStops('{"id":"x"}'), throwsFormatException);
    });
  });
}
