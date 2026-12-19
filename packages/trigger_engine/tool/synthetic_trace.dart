import 'dart:io';

import 'package:trigger_engine/testing.dart';
import 'package:trigger_engine/trigger_engine.dart';

/// Genera una traza sintética de demostración (no es Córdoba real).
///
/// Uso: `dart run tool/synthetic_trace.dart salida.jsonl [ruido_m] [precision_m] [semilla]`
void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln(
      'Uso: dart run tool/synthetic_trace.dart <salida.jsonl> '
      '[ruido_m=12] [precision_m=20] [semilla=1]',
    );
    exit(64);
  }
  final noise = args.length > 1 ? double.parse(args[1]) : 12.0;
  final accuracy = args.length > 2 ? double.parse(args[2]) : 20.0;
  final seed = args.length > 3 ? int.parse(args[3]) : 1;

  final start = DateTime.utc(2026, 12, 4, 10);
  const origin = GeoPoint(37.8840, -4.7790);
  final points = [
    origin,
    origin.offset(160, 80),
    origin.offset(160, 80).offset(140, 10),
    origin.offset(160, 80).offset(140, 10).offset(180, 300),
    origin.offset(160, 80).offset(140, 10).offset(180, 300).offset(120, 220),
  ];
  final stops = [
    for (var i = 1; i < points.length; i++)
      StopConfig(
        id: 'p$i',
        title: 'Parada $i',
        position: points[i],
        mode: i.isEven
            ? ActivationMode.semiAutomatic
            : ActivationMode.automatic,
      ),
  ];
  const pause = Duration(seconds: 90);
  final fixes = syntheticWalk(
    points,
    start: start,
    noiseSigma: noise,
    reportedAccuracy: accuracy,
    seed: seed,
    pauses: {for (var i = 1; i < points.length; i++) i: pause},
  );

  // Marcador de verdad de campo: primera posición en pausa junto a cada parada.
  final markers = <TraceRecord>[];
  var searchFrom = 0;
  for (final stop in stops) {
    for (var i = searchFrom; i < fixes.length; i++) {
      final f = fixes[i];
      if (f.speed == 0 && i > 0 && fixes[i - 1].speed != 0) {
        markers.add(TraceMarker(f.timestamp, stop.id));
        searchFrom = i + 1;
        break;
      }
    }
  }

  final end = fixes.last.timestamp;
  final trace = Trace([
    TraceMeta(
      startedAt: start,
      stops: stops,
      device: 'sintético (ruido ${noise}m, semilla $seed)',
      settings: {'synthetic': true},
    ),
    TraceBattery(start, 95),
    for (final f in fixes) TraceFix(f),
    ...markers,
    TraceBattery(end, 93),
  ]);
  File(args[0]).writeAsStringSync(trace.encode());
  stdout.writeln(
    'Traza escrita en ${args[0]}: ${fixes.length} posiciones, '
    '${stops.length} paradas, ${markers.length} marcadores.',
  );
}
