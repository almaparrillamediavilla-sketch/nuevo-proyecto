import 'dart:math' as math;

import 'config.dart';
import 'engine.dart';
import 'events.dart';
import 'location_fix.dart';
import 'stop.dart';
import 'trace.dart';

/// Resultado del motor para una parada al reproducir una traza.
class StopReport {
  StopReport(this.stop);

  final StopConfig stop;

  /// Primer momento en que el motor detectó la llegada (activación automática
  /// o petición de confirmación).
  DateTime? detectedAt;

  /// `activated` o `needsConfirmation`.
  String? detectionType;

  /// Distancia real al punto en el momento de la detección (última posición).
  double? detectionDistance;

  /// Primer marcador «estoy aquí» de la persona que probó la ruta.
  DateTime? markerAt;

  int activations = 0;
  int outOfOrderPrompts = 0;

  bool get detected => detectedAt != null;

  /// Positivo: el motor detectó después del marcador; negativo: antes.
  Duration? get delay => (detectedAt != null && markerAt != null)
      ? detectedAt!.difference(markerAt!)
      : null;

  Map<String, Object?> toJson() => {
    'stopId': stop.id,
    if (stop.title != null) 'title': stop.title,
    'detected': detected,
    'detectionType': detectionType,
    'detectedAt': detectedAt?.toUtc().toIso8601String(),
    'markerAt': markerAt?.toUtc().toIso8601String(),
    'delaySeconds': delay == null ? null : delay!.inMilliseconds / 1000,
    'detectionDistance': detectionDistance == null
        ? null
        : double.parse(detectionDistance!.toStringAsFixed(1)),
    'activations': activations,
    'outOfOrderPrompts': outOfOrderPrompts,
  };
}

/// Informe de una reproducción.
class ReplayReport {
  ReplayReport({
    required this.config,
    required this.stops,
    required this.events,
    required this.totalFixes,
    required this.acceptedFixes,
    required this.medianAccuracy,
    required this.p90Accuracy,
    required this.maxGap,
    required this.gpsLostEpisodes,
    required this.duration,
    required this.batteryPerHour,
  });

  final TriggerConfig config;
  final List<StopReport> stops;
  final List<TriggerEvent> events;
  final int totalFixes;
  final int acceptedFixes;
  final double? medianAccuracy;
  final double? p90Accuracy;
  final Duration? maxGap;
  final int gpsLostEpisodes;
  final Duration duration;

  /// Puntos de batería consumidos por hora, si la traza lo permite.
  final double? batteryPerHour;

  int get detectedCount => stops.where((s) => s.detected).length;
  int get missedCount => stops.length - detectedCount;
  int get outOfOrderPrompts =>
      stops.fold(0, (sum, s) => sum + s.outOfOrderPrompts);

  /// Paradas activadas más de una vez (debe ser siempre 0).
  int get duplicateActivations => stops.where((s) => s.activations > 1).length;

  double get detectionRate => stops.isEmpty ? 0 : detectedCount / stops.length;

  /// Media del valor absoluto del retraso respecto a los marcadores.
  double? get meanAbsDelaySeconds {
    final delays = [
      for (final s in stops)
        if (s.delay != null) s.delay!.inMilliseconds.abs() / 1000,
    ];
    if (delays.isEmpty) return null;
    return delays.reduce((a, b) => a + b) / delays.length;
  }

  /// La detección más adelantada respecto a su marcador (segundos, negativo).
  double? get earliestDetectionSeconds {
    final delays = [
      for (final s in stops)
        if (s.delay != null) s.delay!.inMilliseconds / 1000,
    ];
    if (delays.isEmpty) return null;
    return delays.reduce(math.min);
  }

  Map<String, Object?> toJson() => {
    'config': config.toJson(),
    'summary': {
      'stops': stops.length,
      'detected': detectedCount,
      'missed': missedCount,
      'detectionRate': double.parse(detectionRate.toStringAsFixed(3)),
      'duplicateActivations': duplicateActivations,
      'outOfOrderPrompts': outOfOrderPrompts,
      'meanAbsDelaySeconds': meanAbsDelaySeconds,
      'earliestDetectionSeconds': earliestDetectionSeconds,
      'totalFixes': totalFixes,
      'acceptedFixes': acceptedFixes,
      'medianAccuracy': medianAccuracy,
      'p90Accuracy': p90Accuracy,
      'maxGapSeconds': maxGap == null ? null : maxGap!.inMilliseconds / 1000,
      'gpsLostEpisodes': gpsLostEpisodes,
      'durationMinutes': double.parse(
        (duration.inSeconds / 60).toStringAsFixed(1),
      ),
      'batteryPerHour': batteryPerHour,
    },
    'stops': [for (final s in stops) s.toJson()],
  };

  String toMarkdown() {
    String fmt(double? v, [int digits = 1]) =>
        v == null ? '—' : v.toStringAsFixed(digits);
    final b = StringBuffer()
      ..writeln('## Informe de reproducción')
      ..writeln()
      ..writeln('| Métrica | Valor |')
      ..writeln('|---|---|')
      ..writeln(
        '| Paradas detectadas | $detectedCount de ${stops.length} '
        '(${(detectionRate * 100).toStringAsFixed(0)} %) |',
      )
      ..writeln('| Activaciones repetidas | $duplicateActivations |')
      ..writeln('| Avisos fuera de orden | $outOfOrderPrompts |')
      ..writeln(
        '| Retraso medio absoluto respecto a marcadores | '
        '${fmt(meanAbsDelaySeconds)} s |',
      )
      ..writeln(
        '| Detección más adelantada | '
        '${fmt(earliestDetectionSeconds)} s |',
      )
      ..writeln(
        '| Posiciones (aceptadas / total) | $acceptedFixes / $totalFixes |',
      )
      ..writeln(
        '| Precisión declarada (mediana / p90) | '
        '${fmt(medianAccuracy)} m / ${fmt(p90Accuracy)} m |',
      )
      ..writeln(
        '| Mayor hueco entre posiciones | '
        '${maxGap == null ? '—' : '${maxGap!.inSeconds} s'} |',
      )
      ..writeln('| Pérdidas de señal | $gpsLostEpisodes |')
      ..writeln(
        '| Duración | ${(duration.inSeconds / 60).toStringAsFixed(1)} min |',
      )
      ..writeln('| Batería | ${fmt(batteryPerHour)} %/h |')
      ..writeln()
      ..writeln(
        '| Parada | Detectada | Tipo | Retraso vs marcador | '
        'Distancia al detectar | Avisos fuera de orden |',
      )
      ..writeln('|---|---|---|---|---|---|');
    for (final s in stops) {
      final name = s.stop.title == null
          ? s.stop.id
          : '${s.stop.title} (${s.stop.id})';
      final delay = s.delay == null
          ? '—'
          : '${(s.delay!.inMilliseconds / 1000).toStringAsFixed(1)} s';
      b.writeln(
        '| $name | ${s.detected ? 'sí' : '**no**'} | '
        '${s.detectionType ?? '—'} | $delay | '
        '${s.detectionDistance == null ? '—' : '${s.detectionDistance!.toStringAsFixed(1)} m'} | '
        '${s.outOfOrderPrompts} |',
      );
    }
    return b.toString();
  }
}

/// Reproduce una traza con el motor.
///
/// Simula a la persona usuaria: confirma al instante las llegadas
/// semiautomáticas ([autoConfirm]) y da por terminado cada episodio en cuanto
/// se activa, para que la siguiente parada pase a ser la siguiente.
ReplayReport replayTrace(
  Trace trace, {
  TriggerConfig config = const TriggerConfig(),
  List<StopConfig>? stops,
  bool sequential = true,
  bool autoConfirm = true,
  Duration tickInterval = const Duration(seconds: 1),
}) {
  final routeStops = stops ?? trace.meta?.stops ?? const <StopConfig>[];
  if (routeStops.isEmpty) {
    throw ArgumentError('La traza no define paradas y no se han indicado.');
  }
  final fixes = [...trace.fixes]
    ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  if (fixes.isEmpty) throw ArgumentError('La traza no contiene posiciones.');

  final engine = TriggerEngine(
    stops: routeStops,
    config: config,
    sequential: sequential,
  );
  final reports = {for (final s in routeStops) s.id: StopReport(s)};
  for (final m in trace.markers) {
    final r = reports[m.stopId];
    if (r != null && r.markerAt == null) r.markerAt = m.timestamp;
  }

  final allEvents = <TriggerEvent>[];
  var gpsLostEpisodes = 0;
  LocationFix? lastFix;

  void handle(List<TriggerEvent> events) {
    final queue = [...events];
    while (queue.isNotEmpty) {
      final e = queue.removeAt(0);
      allEvents.add(e);
      switch (e) {
        case StopActivated(:final stopId, :final at):
          final r = reports[stopId]!;
          r.activations++;
          if (r.detectedAt == null) {
            r.detectedAt = at;
            r.detectionType = 'activated';
            r.detectionDistance = lastFix?.position.distanceTo(r.stop.position);
          }
          queue.addAll(engine.complete(stopId, at));
        case ArrivalNeedsConfirmation(:final stopId, :final at):
          final r = reports[stopId]!;
          if (r.detectedAt == null) {
            r.detectedAt = at;
            r.detectionType = 'needsConfirmation';
            r.detectionDistance = lastFix?.position.distanceTo(r.stop.position);
          }
          if (autoConfirm) queue.addAll(engine.confirmArrival(stopId, at));
        case OutOfOrderArrival(:final stopId):
          reports[stopId]!.outOfOrderPrompts++;
        case GpsSignalLost():
          gpsLostEpisodes++;
        default:
          break;
      }
    }
  }

  DateTime? clock;
  for (final fix in fixes) {
    if (clock != null) {
      var t = clock.add(tickInterval);
      while (t.isBefore(fix.timestamp)) {
        handle(engine.tick(t));
        t = t.add(tickInterval);
      }
    }
    lastFix = fix;
    handle(engine.process(fix));
    clock = fix.timestamp;
  }

  final accuracies = [for (final f in fixes) f.accuracy]..sort();
  double? percentile(double p) => accuracies.isEmpty
      ? null
      : accuracies[((accuracies.length - 1) * p).round()];

  Duration? maxGap;
  for (var i = 1; i < fixes.length; i++) {
    final gap = fixes[i].timestamp.difference(fixes[i - 1].timestamp);
    if (maxGap == null || gap > maxGap) maxGap = gap;
  }

  final duration = fixes.last.timestamp.difference(fixes.first.timestamp);

  double? batteryPerHour;
  final battery = [...trace.battery]
    ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  if (battery.length >= 2) {
    final span = battery.last.timestamp.difference(battery.first.timestamp);
    if (span >= const Duration(minutes: 10)) {
      final drop = battery.first.level - battery.last.level;
      batteryPerHour = drop / (span.inSeconds / 3600);
    }
  }

  return ReplayReport(
    config: config,
    stops: [for (final s in routeStops) reports[s.id]!],
    events: allEvents,
    totalFixes: fixes.length,
    acceptedFixes: fixes.where((f) => f.accuracy <= config.maxAccuracy).length,
    medianAccuracy: percentile(0.5),
    p90Accuracy: percentile(0.9),
    maxGap: maxGap,
    gpsLostEpisodes: gpsLostEpisodes,
    duration: duration,
    batteryPerHour: batteryPerHour,
  );
}

/// Copia de las paradas con otro radio de llegada (para calibrar).
List<StopConfig> withArrivalRadius(List<StopConfig> stops, double radius) => [
  for (final s in stops)
    StopConfig(
      id: s.id,
      title: s.title,
      position: s.position,
      mode: s.mode,
      arrivalRadius: radius,
      approachRadius: math.max(s.approachRadius, radius * 2),
    ),
];

/// Una fila del barrido de parámetros.
class SweepRow {
  SweepRow(this.arrivalRadius, this.consecutiveFixes, this.report);

  final double arrivalRadius;
  final int consecutiveFixes;
  final ReplayReport report;
}

/// Reproduce la traza con varias combinaciones de radio y posiciones
/// consecutivas para elegir los valores por defecto con datos reales.
List<SweepRow> sweepTrace(
  Trace trace, {
  List<double> radii = const [20, 25, 30, 35, 40, 45],
  List<int> consecutive = const [1, 2, 3],
  TriggerConfig base = const TriggerConfig(),
}) {
  final stops = trace.meta?.stops ?? const <StopConfig>[];
  return [
    for (final r in radii)
      for (final c in consecutive)
        SweepRow(
          r,
          c,
          replayTrace(
            trace,
            stops: withArrivalRadius(stops, r),
            config: base.copyWith(requiredConsecutiveFixes: c),
          ),
        ),
  ];
}

String sweepToMarkdown(List<SweepRow> rows) {
  final b = StringBuffer()
    ..writeln(
      '| Radio (m) | Consecutivas | Detectadas | Repetidas | '
      'Fuera de orden | Retraso medio abs. (s) | Más adelantada (s) |',
    )
    ..writeln('|---|---|---|---|---|---|---|');
  for (final row in rows) {
    final r = row.report;
    b.writeln(
      '| ${row.arrivalRadius.toStringAsFixed(0)} | '
      '${row.consecutiveFixes} | ${r.detectedCount}/${r.stops.length} | '
      '${r.duplicateActivations} | ${r.outOfOrderPrompts} | '
      '${r.meanAbsDelaySeconds?.toStringAsFixed(1) ?? '—'} | '
      '${r.earliestDetectionSeconds?.toStringAsFixed(1) ?? '—'} |',
    );
  }
  return b.toString();
}
