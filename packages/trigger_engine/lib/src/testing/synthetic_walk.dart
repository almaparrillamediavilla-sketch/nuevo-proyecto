import 'dart:math' as math;

import '../geo.dart';
import '../location_fix.dart';

/// Genera una caminata sintética entre puntos, con ruido gaussiano opcional.
///
/// Sirve para probar el motor hasta tener trazas reales de Córdoba
/// (Fase 0.5); entonces las trazas reales se convierten en casos de prueba.
List<LocationFix> syntheticWalk(
  List<GeoPoint> waypoints, {
  required DateTime start,
  double speed = 1.3,
  Duration interval = const Duration(seconds: 1),
  double noiseSigma = 0,
  double reportedAccuracy = 5,
  Map<int, Duration> pauses = const {},
  int seed = 1,
  bool reportSpeed = true,
}) {
  final random = math.Random(seed);
  final fixes = <LocationFix>[];
  var t = start;
  final stepSeconds = interval.inMilliseconds / 1000;

  LocationFix sample(GeoPoint truth, double currentSpeed) {
    var position = truth;
    if (noiseSigma > 0) {
      final dx = _gaussian(random) * noiseSigma;
      final dy = _gaussian(random) * noiseSigma;
      final dist = math.sqrt(dx * dx + dy * dy);
      final bearing = (math.atan2(dx, dy) * 180 / math.pi + 360) % 360;
      position = truth.offset(dist, bearing);
    }
    return LocationFix(
      position: position,
      accuracy: reportedAccuracy,
      speed: reportSpeed ? currentSpeed : null,
      timestamp: t,
    );
  }

  void pauseAt(GeoPoint p, Duration pause) {
    final end = t.add(pause);
    while (t.isBefore(end)) {
      fixes.add(sample(p, 0));
      t = t.add(interval);
    }
  }

  if (pauses[0] != null) pauseAt(waypoints.first, pauses[0]!);

  for (var i = 1; i < waypoints.length; i++) {
    final from = waypoints[i - 1];
    final to = waypoints[i];
    final length = from.distanceTo(to);
    final bearing = from.bearingTo(to);
    var travelled = 0.0;
    while (travelled < length) {
      fixes.add(sample(from.offset(travelled, bearing), speed));
      t = t.add(interval);
      travelled += speed * stepSeconds;
    }
    final pause = pauses[i];
    if (pause != null) pauseAt(to, pause);
  }
  fixes.add(sample(waypoints.last, 0));
  return fixes;
}

double _gaussian(math.Random r) {
  // Box-Muller.
  final u1 = math.max(r.nextDouble(), 1e-12);
  final u2 = r.nextDouble();
  return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
}
