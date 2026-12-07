import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../content/models.dart';
import '../content/places.dart';
import 'route_builder.dart';

/// De dónde sale el punto de una parada en el plano.
enum PointSource {
  /// El punto aproximado de la parada, en `places.json`.
  place,

  /// El de un lugar cercano (`near` en `places.json`).
  near,

  /// No se sabe dónde está.
  unknown,
}

/// Una parada en el plano y el tramo a pie que lleva hasta ella.
class PlanStop {
  const PlanStop({
    required this.stop,
    required this.point,
    required this.source,
    this.meters,
    this.walk,
  });

  final StopContent stop;
  final GeoPoint? point;
  final PointSource source;

  /// Desde la parada anterior o, en la primera, desde el punto de partida.
  /// `null` si no hay tramo o falta alguno de sus dos puntos.
  final double? meters;
  final Duration? walk;
}

/// La ruta vista antes de empezar: dónde está cada parada y cuánto se camina
/// entre ellas. Sale de `places.json`, sin conexión, igual que las cuentas
/// del motor de rutas a medida; las distancias son estimaciones
/// ([walkingMeters]), no caminos por calles. Los puntos marcados en la calle
/// no entran, para que las cifras coincidan en todas las pantallas.
class RoutePlan {
  const RoutePlan._({
    required this.stops,
    required this.pace,
    required this.start,
    required this.startLabel,
  });

  /// [start]: de dónde se sale, si se sabe.
  factory RoutePlan.of(
    RouteContent route, {
    required StopPlaces places,
    Pace pace = Pace.normal,
    GeoPoint? start,
    String? startLabel,
  }) {
    final stops = <PlanStop>[];
    GeoPoint? previous = start;
    for (final s in route.stops) {
      final point = places.of(s.id);
      final source = point == null
          ? PointSource.unknown
          : places.near.contains(s.id)
          ? PointSource.near
          : PointSource.place;
      final meters = previous != null && point != null ? walkingMeters(previous, point) : null;
      stops.add(
        PlanStop(
          stop: s,
          point: point,
          source: source,
          meters: meters,
          walk: meters == null ? null : walkingTime(meters, pace),
        ),
      );
      // Sin punto no se puede medir el tramo siguiente.
      previous = point;
    }
    return RoutePlan._(stops: stops, pace: pace, start: start, startLabel: startLabel);
  }

  final List<PlanStop> stops;
  final Pace pace;
  final GeoPoint? start;

  /// «la Sinagoga», «ti»…
  final String? startLabel;

  /// Metros a pie de la primera parada a la última.
  double get meters => stops.skip(1).fold(0.0, (m, s) => m + (s.meters ?? 0));

  /// Del punto de partida a la primera parada, si se sabe.
  double? get startMeters => start == null ? null : stops.firstOrNull?.meters;

  /// Caminando, incluido el camino desde el punto de partida.
  Duration get walk => walkingTime(meters + (startMeters ?? 0), pace);

  /// Paradas sin punto conocido: no salen en el plano ni en las distancias.
  int get unlocated => stops.where((s) => s.point == null).length;

  bool get hasOptional => stops.any((s) => s.stop.optional);
}
