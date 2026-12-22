import 'geo.dart';

/// Una posición tal como la entrega el sistema de localización.
class LocationFix {
  const LocationFix({
    required this.position,
    required this.accuracy,
    required this.timestamp,
    this.speed,
  });

  final GeoPoint position;

  /// Radio de confianza horizontal en metros que declara el sistema.
  final double accuracy;

  /// Velocidad en m/s, o `null` si el sistema no la proporciona.
  final double? speed;

  final DateTime timestamp;

  Map<String, Object?> toJson() => {
    't': timestamp.toUtc().toIso8601String(),
    ...position.toJson(),
    'acc': accuracy,
    if (speed != null) 'spd': speed,
  };

  factory LocationFix.fromJson(Map<String, Object?> json) => LocationFix(
    position: GeoPoint.fromJson(json),
    accuracy: (json['acc']! as num).toDouble(),
    speed: (json['spd'] as num?)?.toDouble(),
    timestamp: DateTime.parse(json['t']! as String),
  );
}
