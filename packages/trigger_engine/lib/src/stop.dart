import 'geo.dart';

/// Cómo se activa el contenido de una parada al llegar.
enum ActivationMode {
  /// El episodio empieza solo al detectar la llegada.
  automatic,

  /// Se avisa de la llegada y el usuario confirma (botón de los auriculares,
  /// pantalla bloqueada o pantalla). Recomendado para paradas con observación.
  semiAutomatic,

  /// El GPS no activa nada; el usuario avanza a mano.
  manual,
}

/// Configuración de una parada de la ruta (un punto de experiencia).
class StopConfig {
  StopConfig({
    required this.id,
    required this.position,
    this.title,
    this.arrivalRadius = 30,
    this.approachRadius = 100,
    this.mode = ActivationMode.automatic,
  }) {
    if (arrivalRadius <= 0) {
      throw ArgumentError.value(arrivalRadius, 'arrivalRadius', 'debe ser > 0');
    }
    if (approachRadius <= arrivalRadius) {
      throw ArgumentError.value(
        approachRadius,
        'approachRadius',
        'debe ser mayor que arrivalRadius',
      );
    }
  }

  final String id;

  /// Punto de vista: dónde debe situarse el usuario (no el monumento).
  final GeoPoint position;
  final String? title;

  /// Radio de llegada en metros (orientativo: 25–40 según el entorno).
  final double arrivalRadius;

  /// Radio de aproximación en metros (orientativo: 80–120).
  final double approachRadius;

  /// Modo recomendado por el contenido de la parada.
  final ActivationMode mode;

  Map<String, Object?> toJson() => {
    'id': id,
    if (title != null) 'title': title,
    ...position.toJson(),
    'arrivalRadius': arrivalRadius,
    'approachRadius': approachRadius,
    'mode': mode.name,
  };

  factory StopConfig.fromJson(Map<String, Object?> json) => StopConfig(
    id: json['id']! as String,
    title: json['title'] as String?,
    position: GeoPoint.fromJson(json),
    arrivalRadius: (json['arrivalRadius'] as num?)?.toDouble() ?? 30,
    approachRadius: (json['approachRadius'] as num?)?.toDouble() ?? 100,
    mode: ActivationMode.values.byName(
      (json['mode'] as String?) ?? ActivationMode.automatic.name,
    ),
  );
}
