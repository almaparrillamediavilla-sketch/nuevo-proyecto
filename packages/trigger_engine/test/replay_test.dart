import 'package:test/test.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'package:trigger_engine/testing.dart';

final t0 = DateTime.utc(2026, 12, 4, 10);
const base = GeoPoint(37.8840, -4.7790);
final p1 = base.offset(150, 90);
final p2 = p1.offset(200, 0);

Trace buildTrace({double noise = 0, int seed = 1}) {
  final stops = [
    StopConfig(id: 'p1', title: 'Parada 1', position: p1),
    StopConfig(id: 'p2', position: p2, mode: ActivationMode.semiAutomatic),
  ];
  final fixes = syntheticWalk(
    [base, p1, p2],
    start: t0,
    noiseSigma: noise,
    reportedAccuracy: noise == 0 ? 5 : 18,
    seed: seed,
    pauses: {1: const Duration(seconds: 40), 2: const Duration(seconds: 40)},
  );
  final arrivalP1 = fixes
      .firstWhere((f) => f.speed == 0 && f.position.distanceTo(p1) < 40)
      .timestamp;
  return Trace([
    TraceMeta(startedAt: t0, stops: stops, device: 'sintético'),
    for (final f in fixes) TraceFix(f),
    TraceMarker(arrivalP1, 'p1'),
    TraceBattery(t0, 90),
    TraceBattery(t0.add(const Duration(minutes: 30)), 88),
  ]);
}

void main() {
  test('el formato JSON Lines es reversible', () {
    final trace = buildTrace();
    final parsed = Trace.parse(trace.encode());
    expect(parsed.fixes, hasLength(trace.fixes.length));
    expect(parsed.meta!.stops.map((s) => s.id), ['p1', 'p2']);
    expect(parsed.meta!.stops.last.mode, ActivationMode.semiAutomatic);
    expect(parsed.markers.single.stopId, 'p1');
    expect(parsed.battery, hasLength(2));
  });

  test('las líneas vacías o de tipo desconocido se ignoran', () {
    final parsed = Trace.parse('\n{"type":"futuro","x":1}\n');
    expect(parsed.records, isEmpty);
  });

  test('el informe mide detección, retraso y batería', () {
    final report = replayTrace(buildTrace());
    expect(report.detectedCount, 2);
    expect(report.duplicateActivations, 0);
    expect(report.stops.first.detectionType, 'activated');
    expect(report.stops.last.detectionType, 'needsConfirmation');
    expect(report.stops.first.delay, isNotNull);
    expect(report.stops.first.delay!.inSeconds.abs(), lessThan(30));
    expect(report.batteryPerHour, closeTo(4, 0.01));
    expect(report.toMarkdown(), contains('Paradas detectadas | 2 de 2'));
  });

  test('el barrido prueba todas las combinaciones', () {
    final rows = sweepTrace(
      buildTrace(noise: 10),
      radii: [20, 30],
      consecutive: [1, 2],
    );
    expect(rows, hasLength(4));
    expect(
      sweepToMarkdown(rows).split('\n').where((l) => l.startsWith('| 2')),
      isNotEmpty,
    );
  });
}
