import 'dart:math' as math;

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
/// entre ellas. Sale de `places.json` y del mapa de calles de la ciudad,
/// igual que las cuentas del motor de rutas a medida: metros por las calles
/// ([walkingBetween]) o, sin mapa, estimados ([walkingMeters]). Los puntos
/// marcados en la calle no entran, para que las cifras coincidan en todas
/// las pantallas.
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
    String? previousId;
    for (final s in route.stops) {
      final point = places.of(s.id);
      final source = point == null
          ? PointSource.unknown
          : places.near.contains(s.id)
          ? PointSource.near
          : PointSource.place;
      final meters = point == null || previous == null
          ? null
          : previousId != null
          ? walkingBetween(places, previousId, s.id)
          : walkingFrom(places, previous, s.id);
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
      previousId = point == null ? null : s.id;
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

  /// Mirando: un rato en cada parada, como cuenta el motor de rutas.
  Duration get look => Duration(minutes: RouteBuilder.lookMinutes * stops.length);

  /// Duración total estimada: escuchar [listen], mirar y caminar.
  Duration total(Duration listen) => listen + look + walk;

  /// Paradas sin punto conocido: no salen en el plano ni en las distancias.
  int get unlocated => stops.where((s) => s.point == null).length;

  bool get hasOptional => stops.any((s) => s.stop.optional);

  /// Paradas intermedias que admite un enlace de Google Maps al abrirse en
  /// su app (en el navegador del móvil, solo 3).
  static const mapsWaypoints = 9;

  /// La ruta a pie en Google Maps, con las paradas en orden (y la salida, si
  /// la hay). Son enlaces normales (Maps URLs), sin clave ni cuenta. Si no
  /// caben en uno, se parte en tramos que se solapan en una parada.
  List<MapsLink> googleMapsLinks({int maxWaypoints = mapsWaypoints}) {
    final points = <({GeoPoint at, int? number})>[
      if (start case final s?) (at: s, number: null),
      for (final s in stops)
        if (s.point case final p?) (at: p, number: s.stop.number),
    ];
    String coords(GeoPoint p) =>
        '${p.latitude.toStringAsFixed(6)},${p.longitude.toStringAsFixed(6)}';
    final per = maxWaypoints + 2;
    return [
      for (var i = 0; i < points.length - 1; i += per - 1)
        () {
          final part = points.sublist(i, math.min(i + per, points.length));
          return MapsLink(
            uri: Uri.https('www.google.com', '/maps/dir/', {
              'api': '1',
              'origin': coords(part.first.at),
              'destination': coords(part.last.at),
              if (part.length > 2)
                'waypoints': [for (final p in part.sublist(1, part.length - 1)) coords(p.at)]
                    .join('|'),
              'travelmode': 'walking',
            }),
            fromStart: part.first.number == null,
            first: part.firstWhere((p) => p.number != null).number!,
            last: part.last.number!,
          );
        }(),
    ];
  }
}

/// Un enlace a Google Maps con el camino a pie de una parte de la ruta.
class MapsLink {
  const MapsLink({
    required this.uri,
    required this.fromStart,
    required this.first,
    required this.last,
  });

  final Uri uri;

  /// Empieza en el punto de partida, no en una parada.
  final bool fromStart;

  /// Números de la primera y la última parada que lleva.
  final int first, last;
}
