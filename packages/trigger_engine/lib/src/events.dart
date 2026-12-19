/// Eventos que emite el motor. La capa de audio e interfaz decide qué hacer
/// con ellos (por ejemplo, poner en cola un episodio si ya suena otro).
sealed class TriggerEvent {
  const TriggerEvent(this.at);

  final DateTime at;

  /// Nombre estable del tipo, para registros y trazas.
  String get type;

  Map<String, Object?> toJson() => {
    'type': type,
    't': at.toUtc().toIso8601String(),
  };
}

/// Clase base de los eventos asociados a una parada.
sealed class StopEvent extends TriggerEvent {
  const StopEvent(super.at, this.stopId);

  final String stopId;

  @override
  Map<String, Object?> toJson() => {...super.toJson(), 'stopId': stopId};
}

/// El usuario entra en la zona de aproximación de la siguiente parada.
final class ApproachingStop extends StopEvent {
  const ApproachingStop(super.at, super.stopId, this.distance);

  final double distance;

  @override
  String get type => 'approaching';

  @override
  Map<String, Object?> toJson() => {
    ...super.toJson(),
    'distance': double.parse(distance.toStringAsFixed(1)),
  };
}

/// Llegada detectada en una parada semiautomática: hay que pedir confirmación.
final class ArrivalNeedsConfirmation extends StopEvent {
  const ArrivalNeedsConfirmation(super.at, super.stopId);

  @override
  String get type => 'needsConfirmation';
}

/// Por qué se activó una parada.
enum ActivationCause { automatic, confirmed, manual }

/// El contenido de la parada debe empezar (o ponerse en cola).
final class StopActivated extends StopEvent {
  const StopActivated(super.at, super.stopId, this.cause);

  final ActivationCause cause;

  @override
  String get type => 'activated';

  @override
  Map<String, Object?> toJson() => {...super.toJson(), 'cause': cause.name};
}

/// El usuario ha llegado a una parada que no es la siguiente. Hay que
/// preguntarle; nunca se reproduce sola.
final class OutOfOrderArrival extends StopEvent {
  const OutOfOrderArrival(super.at, super.stopId);

  @override
  String get type => 'outOfOrder';
}

final class StopCompleted extends StopEvent {
  const StopCompleted(super.at, super.stopId);

  @override
  String get type => 'completed';
}

final class StopSkipped extends StopEvent {
  const StopSkipped(super.at, super.stopId);

  @override
  String get type => 'skipped';
}

final class GpsSignalLost extends TriggerEvent {
  const GpsSignalLost(super.at);

  @override
  String get type => 'gpsLost';
}

final class GpsSignalRecovered extends TriggerEvent {
  const GpsSignalRecovered(super.at);

  @override
  String get type => 'gpsRecovered';
}

/// Empieza o termina la supresión por velocidad (vehículo, bicicleta).
final class SpeedSuppressionChanged extends TriggerEvent {
  const SpeedSuppressionChanged(super.at, {required this.active});

  final bool active;

  @override
  String get type => 'speedSuppression';

  @override
  Map<String, Object?> toJson() => {...super.toJson(), 'active': active};
}
