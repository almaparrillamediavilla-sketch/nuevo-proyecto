import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

/// Dónde está cada parada, aproximadamente, para que el motor de rutas a
/// medida mida distancias. Sale de `content/cities/<ciudad>/places.json`.
///
/// En el recorrido, una parada sin punto marcado lo usa para avisar al
/// acercarse y preguntar al llegar, con radios más anchos; nunca empieza sola.
/// Empezar solas solo lo hacen las paradas con un punto marcado en la calle.
class StopPlaces {
  const StopPlaces(this._points, {this.near = const {}, this.refs = const {}});

  static const empty = StopPlaces({});

  final Map<String, GeoPoint> _points;

  /// Paradas cuyo punto es el de un lugar cercano, no el suyo exacto.
  final Set<String> near;

  /// Artículo de Wikipedia de donde sale el punto de cada parada («ref»).
  final Map<String, String> refs;

  bool get isEmpty => _points.isEmpty;

  GeoPoint? of(String stopId) => _points[stopId];

  /// Paradas de otras rutas con el punto del mismo lugar: pasan por aquí o
  /// muy cerca (con «near», el punto es el de un lugar cercano).
  List<String> samePlace(String stopId) {
    final ref = refs[stopId];
    if (ref == null) return const [];
    final route = stopId.substring(0, stopId.indexOf('/') + 1);
    return [
      for (final e in refs.entries)
        if (e.value == ref && !e.key.startsWith(route)) e.key,
    ];
  }

  /// Lee el archivo de una ciudad. Admite varias ciudades sumando.
  factory StopPlaces.parse(Map<String, Object?> json) {
    final points = <String, GeoPoint>{};
    final near = <String>{};
    final refs = <String, String>{};
    for (final e in (json['stops'] as Map<String, Object?>).entries) {
      final p = e.value as Map<String, Object?>;
      points[e.key] = GeoPoint((p['lat'] as num).toDouble(), (p['lon'] as num).toDouble());
      if (p['near'] == true) near.add(e.key);
      if (p['ref'] case final String ref) refs[e.key] = ref;
    }
    return StopPlaces(points, near: near, refs: refs);
  }

  StopPlaces merge(StopPlaces other) => StopPlaces(
    {..._points, ...other._points},
    near: {...near, ...other.near},
    refs: {...refs, ...other.refs},
  );
}
