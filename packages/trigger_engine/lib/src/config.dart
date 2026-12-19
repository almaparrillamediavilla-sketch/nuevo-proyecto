/// Preferencia del usuario sobre la activación, que se combina con el modo
/// recomendado de cada parada.
enum ActivationPreference {
  /// Usa el modo que recomienda cada parada.
  recommended,

  /// Todo automático.
  automatic,

  /// Pide confirmación siempre.
  alwaysConfirm,

  /// El GPS nunca activa nada.
  manual,
}

/// Parámetros del motor. Los valores por defecto son **hipótesis iniciales**
/// (ver docs/architecture/geolocation.md) que se calibrarán con trazas reales.
class TriggerConfig {
  const TriggerConfig({
    this.maxAccuracy = 50,
    this.accuracyAllowanceCap = 20,
    this.requiredConsecutiveFixes = 2,
    this.dwellDuration = const Duration(seconds: 8),
    this.rearmFactor = 1.5,
    this.maxWalkingSpeed = 2.5,
    this.speedWindow = 3,
    this.gpsLostAfter = const Duration(seconds: 30),
    this.outOfOrderLookahead = 1,
    this.preference = ActivationPreference.recommended,
  }) : assert(maxAccuracy > 0),
       assert(accuracyAllowanceCap >= 0),
       assert(requiredConsecutiveFixes >= 1),
       assert(rearmFactor >= 1),
       assert(speedWindow >= 1),
       assert(outOfOrderLookahead >= 0);

  /// Se descartan las posiciones con un error declarado mayor (metros).
  final double maxAccuracy;

  /// Margen máximo que el error declarado puede añadir al radio de llegada.
  final double accuracyAllowanceCap;

  /// Posiciones consecutivas dentro del radio necesarias para la llegada.
  final int requiredConsecutiveFixes;

  /// Alternativa: permanencia dentro del radio (útil cuando el usuario está
  /// quieto y el sistema deja de enviar posiciones por el filtro de distancia).
  final Duration dwellDuration;

  /// Para rearmar avisos hay que alejarse `rearmFactor × radio`.
  final double rearmFactor;

  /// Por encima de esta velocidad mediana (m/s) no hay activaciones.
  final double maxWalkingSpeed;

  /// Número de velocidades recientes usadas para la mediana.
  final int speedWindow;

  /// Sin posiciones válidas durante este tiempo se considera perdida la señal.
  final Duration gpsLostAfter;

  /// Paradas por delante de la siguiente que, al alcanzarse, generan una
  /// pregunta de llegada fuera de orden (nunca una activación).
  final int outOfOrderLookahead;

  final ActivationPreference preference;

  TriggerConfig copyWith({
    double? maxAccuracy,
    double? accuracyAllowanceCap,
    int? requiredConsecutiveFixes,
    Duration? dwellDuration,
    double? rearmFactor,
    double? maxWalkingSpeed,
    int? speedWindow,
    Duration? gpsLostAfter,
    int? outOfOrderLookahead,
    ActivationPreference? preference,
  }) => TriggerConfig(
    maxAccuracy: maxAccuracy ?? this.maxAccuracy,
    accuracyAllowanceCap: accuracyAllowanceCap ?? this.accuracyAllowanceCap,
    requiredConsecutiveFixes:
        requiredConsecutiveFixes ?? this.requiredConsecutiveFixes,
    dwellDuration: dwellDuration ?? this.dwellDuration,
    rearmFactor: rearmFactor ?? this.rearmFactor,
    maxWalkingSpeed: maxWalkingSpeed ?? this.maxWalkingSpeed,
    speedWindow: speedWindow ?? this.speedWindow,
    gpsLostAfter: gpsLostAfter ?? this.gpsLostAfter,
    outOfOrderLookahead: outOfOrderLookahead ?? this.outOfOrderLookahead,
    preference: preference ?? this.preference,
  );

  Map<String, Object?> toJson() => {
    'maxAccuracy': maxAccuracy,
    'accuracyAllowanceCap': accuracyAllowanceCap,
    'requiredConsecutiveFixes': requiredConsecutiveFixes,
    'dwellSeconds': dwellDuration.inMilliseconds / 1000,
    'rearmFactor': rearmFactor,
    'maxWalkingSpeed': maxWalkingSpeed,
    'speedWindow': speedWindow,
    'gpsLostSeconds': gpsLostAfter.inMilliseconds / 1000,
    'outOfOrderLookahead': outOfOrderLookahead,
    'preference': preference.name,
  };
}
