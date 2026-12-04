import 'dart:math' as math;

/// Radio medio de la Tierra en metros (IUGG).
const double earthRadiusMeters = 6371008.8;

/// Punto geográfico en WGS84 (grados decimales).
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  /// Distancia en metros con la fórmula del haversine. Su error es
  /// despreciable a la escala de un paseo urbano.
  double distanceTo(GeoPoint other) {
    final lat1 = _rad(latitude);
    final lat2 = _rad(other.latitude);
    final dLat = lat2 - lat1;
    final dLon = _rad(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
    return 2 * earthRadiusMeters * math.asin(math.min(1, math.sqrt(a)));
  }

  /// Rumbo inicial hacia [other], en grados (0 = norte, 90 = este).
  double bearingTo(GeoPoint other) {
    final lat1 = _rad(latitude);
    final lat2 = _rad(other.latitude);
    final dLon = _rad(other.longitude - longitude);
    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }

  /// Punto situado a [meters] metros en la dirección [bearingDegrees].
  GeoPoint offset(double meters, double bearingDegrees) {
    final angular = meters / earthRadiusMeters;
    final bearing = _rad(bearingDegrees);
    final lat1 = _rad(latitude);
    final lon1 = _rad(longitude);
    final lat2 = math.asin(
      math.sin(lat1) * math.cos(angular) +
          math.cos(lat1) * math.sin(angular) * math.cos(bearing),
    );
    final lon2 =
        lon1 +
        math.atan2(
          math.sin(bearing) * math.sin(angular) * math.cos(lat1),
          math.cos(angular) - math.sin(lat1) * math.sin(lat2),
        );
    return GeoPoint(_deg(lat2), _deg(lon2));
  }

  Map<String, Object?> toJson() => {'lat': latitude, 'lon': longitude};

  factory GeoPoint.fromJson(Map<String, Object?> json) => GeoPoint(
    (json['lat']! as num).toDouble(),
    (json['lon']! as num).toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() =>
      'GeoPoint(${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)})';
}

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;
