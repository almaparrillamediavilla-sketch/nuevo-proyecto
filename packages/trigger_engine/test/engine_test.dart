import 'package:test/test.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'package:trigger_engine/testing.dart';

final t0 = DateTime.utc(2026, 12, 4, 10);
const base = GeoPoint(37.8840, -4.7790);
final p1 = base.offset(150, 90);
final p2 = p1.offset(200, 0);
final p3 = p2.offset(200, 270);

List<StopConfig> route({ActivationMode mode = ActivationMode.automatic}) => [
  StopConfig(id: 'p1', position: p1, mode: mode),
  StopConfig(id: 'p2', position: p2, mode: mode),
  StopConfig(id: 'p3', position: p3, mode: mode),
];

LocationFix fixAt(
  GeoPoint p,
  int second, {
  double accuracy = 5,
  double? speed = 1.2,
}) => LocationFix(
  position: p,
  accuracy: accuracy,
  speed: speed,
  timestamp: t0.add(Duration(seconds: second)),
);

/// Ejecuta posiciones y ticks (1 Hz) y simula a la persona usuaria:
/// completa cada episodio al activarse y confirma si [autoConfirm].
List<TriggerEvent> run(
  TriggerEngine engine,
  List<LocationFix> fixes, {
  bool autoConfirm = true,
}) {
  final out = <TriggerEvent>[];
  void handle(List<TriggerEvent> events) {
    final queue = [...events];
    while (queue.isNotEmpty) {
      final e = queue.removeAt(0);
      out.add(e);
      if (e is StopActivated) queue.addAll(engine.complete(e.stopId, e.at));
      if (e is ArrivalNeedsConfirmation && autoConfirm) {
        queue.addAll(engine.confirmArrival(e.stopId, e.at));
      }
    }
  }

  DateTime? clock;
  for (final f in fixes) {
    if (clock != null) {
      for (
        var t = clock.add(const Duration(seconds: 1));
        t.isBefore(f.timestamp);
        t = t.add(const Duration(seconds: 1))
      ) {
        handle(engine.tick(t));
      }
    }
    handle(engine.process(f));
    clock = f.timestamp;
  }
  return out;
}

List<String> activatedIds(List<TriggerEvent> events) => [
  for (final e in events.whereType<StopActivated>()) e.stopId,
];

void main() {
  group('configuración', () {
    test('rechaza identificadores duplicados', () {
      expect(
        () => TriggerEngine(
          stops: [
            StopConfig(id: 'a', position: p1),
            StopConfig(id: 'a', position: p2),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('el radio de aproximación debe superar al de llegada', () {
      expect(
        () => StopConfig(
          id: 'a',
          position: p1,
          arrivalRadius: 50,
          approachRadius: 40,
        ),
        throwsArgumentError,
      );
    });
  });

  group('caminata limpia', () {
    test('activa cada parada una vez y en orden', () {
      final engine = TriggerEngine(stops: route());
      final events = run(
        engine,
        syntheticWalk(
          [base, p1, p2, p3],
          start: t0,
          pauses: {
            1: const Duration(seconds: 60),
            2: const Duration(seconds: 60),
            3: const Duration(seconds: 60),
          },
        ),
      );
      expect(activatedIds(events), ['p1', 'p2', 'p3']);
      expect(events.whereType<OutOfOrderArrival>(), isEmpty);
      expect(engine.isFinished, isTrue);
    });

    test('anuncia la aproximación antes de la llegada', () {
      final engine = TriggerEngine(stops: route());
      final events = run(engine, syntheticWalk([base, p1], start: t0));
      final approach = events.indexWhere(
        (e) => e is ApproachingStop && e.stopId == 'p1',
      );
      final arrival = events.indexWhere(
        (e) => e is StopActivated && e.stopId == 'p1',
      );
      expect(approach, greaterThanOrEqualTo(0));
      expect(arrival, greaterThan(approach));
    });
  });

  group('ruido GPS', () {
    test('con error de 12 m: 100 % detectadas, sin repeticiones ni desorden '
        '(30 semillas)', () {
      for (var seed = 1; seed <= 30; seed++) {
        final engine = TriggerEngine(stops: route());
        final events = run(
          engine,
          syntheticWalk(
            [base, p1, p2, p3],
            start: t0,
            noiseSigma: 12,
            reportedAccuracy: 20,
            seed: seed,
            pauses: {
              1: const Duration(seconds: 45),
              2: const Duration(seconds: 45),
              3: const Duration(seconds: 45),
            },
          ),
        );
        expect(activatedIds(events), [
          'p1',
          'p2',
          'p3',
        ], reason: 'semilla $seed');
        expect(
          events.whereType<OutOfOrderArrival>(),
          isEmpty,
          reason: 'semilla $seed',
        );
      }
    });

    test('un salto aislado dentro de la zona no activa la parada', () {
      final engine = TriggerEngine(stops: route());
      final far = p1.offset(120, 270);
      final events = [
        ...engine.process(fixAt(far, 0)),
        ...engine.process(fixAt(p1, 1)), // salto por rebote de señal
        ...engine.process(fixAt(far, 2)),
        ...engine.process(fixAt(far, 3)),
      ];
      expect(events.whereType<StopActivated>(), isEmpty);
      expect(engine.statusOf('p1'), isNot(StopStatus.active));
    });

    test('ignora posiciones con error declarado excesivo', () {
      final engine = TriggerEngine(stops: route());
      final events = [
        for (var s = 0; s < 10; s++)
          ...engine.process(fixAt(p1, s, accuracy: 80)),
      ];
      expect(events.whereType<StopActivated>(), isEmpty);
    });
  });

  group('secuencia', () {
    test(
      'llegar a la parada siguiente a la siguiente pregunta una sola vez',
      () {
        final engine = TriggerEngine(stops: route());
        final events = run(
          engine,
          syntheticWalk(
            [base.offset(200, 0), p2],
            start: t0,
            pauses: {1: const Duration(seconds: 90)},
          ),
        );
        expect(events.whereType<OutOfOrderArrival>().map((e) => e.stopId), [
          'p2',
        ]);
        expect(events.whereType<StopActivated>(), isEmpty);
        expect(engine.nextStopId, 'p1');
      },
    );

    test('las paradas lejanas en la secuencia se ignoran', () {
      final engine = TriggerEngine(stops: route());
      final events = run(
        engine,
        syntheticWalk([p3.offset(150, 270), p3], start: t0),
      );
      expect(events.whereType<StopEvent>(), isEmpty);
    });

    test('activar a mano una parada posterior salta las anteriores', () {
      final engine = TriggerEngine(stops: route());
      final events = engine.manualArrival('p2', t0);
      expect(events.first, isA<StopSkipped>());
      expect((events.first as StopSkipped).stopId, 'p1');
      expect(events.last, isA<StopActivated>());
      expect((events.last as StopActivated).cause, ActivationCause.manual);
      engine.complete('p2', t0);
      expect(engine.nextStopId, 'p3');
    });

    test('una parada completada no vuelve a activarse sola', () {
      final engine = TriggerEngine(stops: route());
      run(
        engine,
        syntheticWalk(
          [base, p1],
          start: t0,
          pauses: {1: const Duration(seconds: 20)},
        ),
      );
      expect(engine.statusOf('p1'), StopStatus.completed);
      final later = run(
        engine,
        syntheticWalk(
          [p1.offset(100, 180), p1],
          start: t0.add(const Duration(minutes: 10)),
          pauses: {1: const Duration(seconds: 30)},
        ),
      );
      expect(
        later.whereType<StopActivated>().where((e) => e.stopId == 'p1'),
        isEmpty,
      );
    });

    test('en exploración libre cualquier parada abierta se activa', () {
      final engine = TriggerEngine(stops: route(), sequential: false);
      final events = run(
        engine,
        syntheticWalk(
          [p3.offset(100, 90), p3],
          start: t0,
          pauses: {1: const Duration(seconds: 20)},
        ),
      );
      expect(activatedIds(events), ['p3']);
    });
  });

  group('modos de activación', () {
    test('semiautomática: pide confirmación y activa al confirmar', () {
      final engine = TriggerEngine(
        stops: route(mode: ActivationMode.semiAutomatic),
      );
      final events = run(
        engine,
        syntheticWalk(
          [base, p1],
          start: t0,
          pauses: {1: const Duration(seconds: 20)},
        ),
        autoConfirm: false,
      );
      expect(events.whereType<ArrivalNeedsConfirmation>().single.stopId, 'p1');
      expect(engine.statusOf('p1'), StopStatus.awaitingConfirmation);

      final confirmed = engine.confirmArrival('p1', t0);
      expect(
        (confirmed.single as StopActivated).cause,
        ActivationCause.confirmed,
      );
      expect(engine.confirmArrival('p1', t0), isEmpty);
    });

    test('la preferencia del usuario prevalece sobre la de la parada', () {
      List<TriggerEvent> arriveWith(
        ActivationPreference pref,
        ActivationMode mode,
      ) {
        final engine = TriggerEngine(
          stops: route(mode: mode),
          config: TriggerConfig(preference: pref),
        );
        return run(
          engine,
          syntheticWalk(
            [base, p1],
            start: t0,
            pauses: {1: const Duration(seconds: 20)},
          ),
          autoConfirm: false,
        );
      }

      expect(
        arriveWith(
          ActivationPreference.alwaysConfirm,
          ActivationMode.automatic,
        ).whereType<ArrivalNeedsConfirmation>(),
        hasLength(1),
      );
      expect(
        arriveWith(
          ActivationPreference.automatic,
          ActivationMode.semiAutomatic,
        ).whereType<StopActivated>(),
        hasLength(1),
      );
      final manual = arriveWith(
        ActivationPreference.manual,
        ActivationMode.automatic,
      );
      expect(manual.whereType<StopActivated>(), isEmpty);
      expect(manual.whereType<ArrivalNeedsConfirmation>(), isEmpty);
    });
  });

  group('tiempo y señal', () {
    test('llegada por permanencia aunque no lleguen posiciones nuevas', () {
      final engine = TriggerEngine(
        stops: route(),
        config: const TriggerConfig(requiredConsecutiveFixes: 3),
      );
      expect(engine.process(fixAt(p1, 0)).whereType<StopActivated>(), isEmpty);
      expect(
        engine.tick(t0.add(const Duration(seconds: 7))),
        isNot(contains(isA<StopActivated>())),
      );
      final events = engine.tick(t0.add(const Duration(seconds: 8)));
      expect(events.whereType<StopActivated>().single.stopId, 'p1');
    });

    test('a velocidad de vehículo no hay activaciones', () {
      final engine = TriggerEngine(stops: route());
      final events = run(
        engine,
        syntheticWalk(
          [p1.offset(200, 270), p1.offset(200, 90)],
          start: t0,
          speed: 9,
        ),
      );
      expect(events.whereType<StopActivated>(), isEmpty);
      expect(events.whereType<SpeedSuppressionChanged>().first.active, isTrue);
    });

    test('pérdida y recuperación de la señal', () {
      final engine = TriggerEngine(stops: route());
      engine.process(fixAt(base, 0));
      expect(engine.tick(t0.add(const Duration(seconds: 29))), isEmpty);
      expect(
        engine.tick(t0.add(const Duration(seconds: 30))).single,
        isA<GpsSignalLost>(),
      );
      expect(engine.tick(t0.add(const Duration(seconds: 40))), isEmpty);
      expect(engine.process(fixAt(base, 41)).first, isA<GpsSignalRecovered>());
      expect(engine.gpsLost, isFalse);
    });

    test('la aproximación se anuncia una vez y se rearma al alejarse', () {
      final engine = TriggerEngine(stops: route());
      final inApproach = p1.offset(80, 270);
      final stillNear = p1.offset(140, 270);
      final farAway = p1.offset(200, 270);
      final events = [
        ...engine.process(fixAt(inApproach, 0)),
        ...engine.process(fixAt(stillNear, 1)),
        ...engine.process(fixAt(inApproach, 2)),
        ...engine.process(fixAt(farAway, 3)),
        ...engine.process(fixAt(inApproach, 4)),
      ];
      expect(events.whereType<ApproachingStop>(), hasLength(2));
    });
  });

  group('recuperación', () {
    test('snapshot y restore conservan el progreso', () {
      final engine = TriggerEngine(stops: route());
      run(
        engine,
        syntheticWalk(
          [base, p1],
          start: t0,
          pauses: {1: const Duration(seconds: 20)},
        ),
      );
      engine.process(fixAt(p2, 500)); // p2 queda como candidata
      final snapshot = engine.snapshot();

      final restored = TriggerEngine(stops: route())..restore(snapshot);
      expect(restored.statusOf('p1'), StopStatus.completed);
      expect(restored.statusOf('p2'), StopStatus.pending);
      expect(restored.nextStopId, 'p2');
    });
  });
}
