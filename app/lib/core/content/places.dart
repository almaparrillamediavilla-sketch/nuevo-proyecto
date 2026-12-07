import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

/// Dónde está cada parada, aproximadamente, para que el motor de rutas a
/// medida mida distancias. Sale de `content/cities/<ciudad>/places.json`.
///
/// En el recorrido, una parada sin punto marcado lo usa para avisar al
/// acercarse y preguntar al llegar, con radios más anchos; nunca empieza sola.
/// Empezar solas solo lo hacen las paradas con un punto marcado en la calle.
class StopPlaces {
  const StopPlaces(this._points, {this.near = const {}});

  static const empty = StopPlaces({});

  final Map<String, GeoPoint> _points;

  /// Paradas cuyo punto es el de un lugar cercano, no el suyo exacto.
  final Set<String> near;

  bool get isEmpty => _points.isEmpty;

  GeoPoint? of(String stopId) => _points[stopId];

  /// Lee el archivo de una ciudad. Admite varias ciudades sumando.
  factory StopPlaces.parse(Map<String, Object?> json) {
    final points = <String, GeoPoint>{};
    final near = <String>{};
    for (final e in (json['stops'] as Map<String, Object?>).entries) {
      final p = e.value as Map<String, Object?>;
      points[e.key] = GeoPoint((p['lat'] as num).toDouble(), (p['lon'] as num).toDouble());
      if (p['near'] == true) near.add(e.key);
    }
    return StopPlaces(points, near: near);
  }

  StopPlaces merge(StopPlaces other) =>
      StopPlaces({..._points, ...other._points}, near: {...near, ...other.near});
}
