import 'dart:math' as math;

import 'config.dart';
import 'events.dart';
import 'location_fix.dart';
import 'stop.dart';

/// Estado de una parada dentro de un recorrido.
enum StopStatus {
  pending,
  approaching,
  candidate,
  awaitingConfirmation,
  active,
  completed,
  skipped;

  /// Una parada «abierta» todavía puede detectarse por ubicación.
  bool get isOpen =>
      this == pending || this == approaching || this == candidate;
}

class _StopRuntime {
  _StopRuntime(this.config);

  final StopConfig config;
  StopStatus status = StopStatus.pending;
  int consecutiveInside = 0;
  DateTime? candidateSince;
  bool lastFixInside = false;
  bool approachAnnounced = false;
  bool outOfOrderPrompted = false;
  double? lastDistance;

  void resetCandidate() {
    consecutiveInside = 0;
    candidateSince = null;
    lastFixInside = false;
  }
}

/// Motor de activación por ubicación.
///
/// Recibe posiciones con [process] y paso del tiempo con [tick], y emite
/// [TriggerEvent]s. No reproduce audio ni toca la interfaz: es lógica pura y
/// determinista, de modo que puede probarse reproduciendo trazas grabadas.
///
/// Reglas (ver docs/architecture/geolocation.md):
/// - Se descartan posiciones con error declarado mayor que `maxAccuracy`.
/// - Llegada: `distancia ≤ radio + min(error, tope)` durante N posiciones
///   consecutivas o durante el tiempo de permanencia.
/// - En modo secuencial solo la siguiente parada se activa; las inmediatamente
///   posteriores generan una pregunta ([OutOfOrderArrival]), nunca audio.
/// - Una parada completada no vuelve a activarse sola.
/// - Con velocidad de vehículo no hay activaciones.
class TriggerEngine {
  TriggerEngine({
    required List<StopConfig> stops,
    this.config = const TriggerConfig(),
    this.sequential = true,
  }) : _stops = [for (final s in stops) _StopRuntime(s)] {
    final ids = <String>{};
    for (final s in stops) {
      if (!ids.add(s.id)) {
        throw ArgumentError('Identificador de parada duplicado: ${s.id}');
      }
    }
  }

  final TriggerConfig config;

  /// `true`: ruta guiada con orden. `false`: exploración libre (cualquier
  /// parada abierta puede activarse).
  final bool sequential;

  final List<_StopRuntime> _stops;
  final List<double> _recentSpeeds = [];
  DateTime? _referenceTime;
  DateTime? _lastAcceptedAt;
  bool _gpsLost = false;
  bool _speedSuppressed = false;

  List<StopConfig> get stops => [for (final s in _stops) s.config];

  bool get gpsLost => _gpsLost;
  bool get speedSuppressed => _speedSuppressed;

  StopStatus statusOf(String stopId) => _byId(stopId).status;

  /// Última distancia calculada a la parada (metros), o `null`.
  double? distanceTo(String stopId) => _byId(stopId).lastDistance;

  /// Siguiente parada por hacer en orden (abierta o esperando confirmación).
  String? get nextStopId {
    final i = _nextIndex();
    return i == null ? null : _stops[i].config.id;
  }

  bool get isFinished => _stops.every(
    (s) => s.status == StopStatus.completed || s.status == StopStatus.skipped,
  );

  /// Procesa una posición nueva.
  List<TriggerEvent> process(LocationFix fix) {
    final now = fix.timestamp;
    _referenceTime ??= now;
    final events = <TriggerEvent>[];

    if (!fix.accuracy.isFinite || fix.accuracy > config.maxAccuracy) {
      events.addAll(_checkGpsLost(now));
      return events;
    }

    _lastAcceptedAt = now;
    if (_gpsLost) {
      _gpsLost = false;
      events.add(GpsSignalRecovered(now));
    }

    events.addAll(_updateSpeed(fix));

    final allowance = math.min(fix.accuracy, config.accuracyAllowanceCap);
    final next = _nextIndex();

    for (var i = 0; i < _stops.length; i++) {
      final stop = _stops[i];
      final d = fix.position.distanceTo(stop.config.position);
      stop.lastDistance = d;
      final rearmDistance = stop.config.arrivalRadius * config.rearmFactor;

      if (stop.outOfOrderPrompted && d > rearmDistance) {
        stop.outOfOrderPrompted = false;
      }
      if (!stop.status.isOpen) continue;

      final role = _roleOf(i, next);
      if (role == _Role.ignored || _speedSuppressed) {
        if (stop.status == StopStatus.candidate) {
          stop.status = StopStatus.approaching;
        }
        stop.resetCandidate();
        continue;
      }

      if (role == _Role.next) {
        events.addAll(_updateApproach(stop, d, now));
      }

      final inside = d <= stop.config.arrivalRadius + allowance;
      if (!inside) {
        if (stop.status == StopStatus.candidate) {
          stop.status = stop.approachAnnounced
              ? StopStatus.approaching
              : StopStatus.pending;
        }
        stop.resetCandidate();
        continue;
      }

      stop.consecutiveInside++;
      stop.candidateSince ??= now;
      stop.lastFixInside = true;
      if (role == _Role.next) stop.status = StopStatus.candidate;

      final dwellReached =
          now.difference(stop.candidateSince!) >= config.dwellDuration;
      if (stop.consecutiveInside >= config.requiredConsecutiveFixes ||
          dwellReached) {
        events.addAll(_arrive(i, role, now));
      }
    }
    return events;
  }

  /// Avanza el reloj sin posición nueva: detecta la pérdida de señal y la
  /// llegada por permanencia cuando el usuario está quieto.
  List<TriggerEvent> tick(DateTime now) {
    _referenceTime ??= now;
    final events = <TriggerEvent>[..._checkGpsLost(now)];
    if (_gpsLost || _speedSuppressed) return events;

    final next = _nextIndex();
    for (var i = 0; i < _stops.length; i++) {
      final stop = _stops[i];
      if (!stop.status.isOpen || !stop.lastFixInside) continue;
      final since = stop.candidateSince;
      if (since == null || now.difference(since) < config.dwellDuration) {
        continue;
      }
      final role = _roleOf(i, next);
      if (role == _Role.ignored) continue;
      events.addAll(_arrive(i, role, now));
    }
    return events;
  }

  /// El usuario confirma una llegada pendiente de confirmación.
  List<TriggerEvent> confirmArrival(String stopId, DateTime at) {
    final stop = _byId(stopId);
    if (stop.status != StopStatus.awaitingConfirmation) return const [];
    stop.status = StopStatus.active;
    stop.resetCandidate();
    return [StopActivated(at, stopId, ActivationCause.confirmed)];
  }

  /// «Ya estoy aquí» o elección de escuchar una parada fuera de orden.
  ///
  /// En modo secuencial, las paradas anteriores aún abiertas se marcan como
  /// saltadas, para que el recorrido continúe desde aquí. Pueden recuperarse
  /// después con otra activación manual.
  List<TriggerEvent> manualArrival(String stopId, DateTime at) {
    final index = _indexOf(stopId);
    final stop = _stops[index];
    if (stop.status == StopStatus.active ||
        stop.status == StopStatus.completed) {
      return const [];
    }
    final events = <TriggerEvent>[];
    if (sequential) {
      for (var i = 0; i < index; i++) {
        final earlier = _stops[i];
        if (earlier.status.isOpen ||
            earlier.status == StopStatus.awaitingConfirmation) {
          earlier.status = StopStatus.skipped;
          earlier.resetCandidate();
          events.add(StopSkipped(at, earlier.config.id));
        }
      }
    }
    stop.status = StopStatus.active;
    stop.resetCandidate();
    events.add(StopActivated(at, stopId, ActivationCause.manual));
    return events;
  }

  /// El episodio de la parada ha terminado.
  List<TriggerEvent> complete(String stopId, DateTime at) {
    final stop = _byId(stopId);
    if (stop.status != StopStatus.active) return const [];
    stop.status = StopStatus.completed;
    stop.resetCandidate();
    return [StopCompleted(at, stopId)];
  }

  /// El usuario salta una parada que aún no se ha completado.
  List<TriggerEvent> skip(String stopId, DateTime at) {
    final stop = _byId(stopId);
    if (stop.status == StopStatus.completed ||
        stop.status == StopStatus.skipped) {
      return const [];
    }
    stop.status = StopStatus.skipped;
    stop.resetCandidate();
    return [StopSkipped(at, stopId)];
  }

  /// Estado serializable para recuperar el recorrido tras un cierre de la app.
  /// Las paradas en curso de detección se restauran como pendientes.
  Map<String, Object?> snapshot() => {
    'version': 1,
    'statuses': {
      for (final s in _stops)
        s.config.id: switch (s.status) {
          StopStatus.approaching ||
          StopStatus.candidate => StopStatus.pending.name,
          _ => s.status.name,
        },
    },
  };

  /// Restaura un [snapshot] sobre un motor recién creado con las mismas
  /// paradas. Las paradas desconocidas se ignoran.
  void restore(Map<String, Object?> snapshot) {
    final statuses = snapshot['statuses'];
    if (statuses is! Map) return;
    for (final s in _stops) {
      final name = statuses[s.config.id];
      if (name is String) {
        s.status = StopStatus.values.byName(name);
        s.resetCandidate();
      }
    }
  }

  // ---------------------------------------------------------------------

  List<TriggerEvent> _arrive(int index, _Role role, DateTime now) {
    final stop = _stops[index];
    stop.resetCandidate();

    if (role == _Role.lookahead) {
      if (stop.outOfOrderPrompted) return const [];
      stop.outOfOrderPrompted = true;
      return [OutOfOrderArrival(now, stop.config.id)];
    }

    switch (_effectiveMode(stop.config)) {
      case ActivationMode.automatic:
        stop.status = StopStatus.active;
        return [StopActivated(now, stop.config.id, ActivationCause.automatic)];
      case ActivationMode.semiAutomatic:
        stop.status = StopStatus.awaitingConfirmation;
        return [ArrivalNeedsConfirmation(now, stop.config.id)];
      case ActivationMode.manual:
        stop.status = stop.approachAnnounced
            ? StopStatus.approaching
            : StopStatus.pending;
        return const [];
    }
  }

  List<TriggerEvent> _updateApproach(
    _StopRuntime stop,
    double d,
    DateTime now,
  ) {
    final rearm = stop.config.approachRadius * config.rearmFactor;
    if (!stop.approachAnnounced && d <= stop.config.approachRadius) {
      stop.approachAnnounced = true;
      if (stop.status == StopStatus.pending) {
        stop.status = StopStatus.approaching;
      }
      return [ApproachingStop(now, stop.config.id, d)];
    }
    if (stop.approachAnnounced && d > rearm) {
      stop.approachAnnounced = false;
      if (stop.status == StopStatus.approaching) {
        stop.status = StopStatus.pending;
      }
    }
    return const [];
  }

  List<TriggerEvent> _updateSpeed(LocationFix fix) {
    final speed = fix.speed;
    if (speed == null || speed < 0 || !speed.isFinite) return const [];
    _recentSpeeds.add(speed);
    if (_recentSpeeds.length > config.speedWindow) _recentSpeeds.removeAt(0);
    if (_recentSpeeds.length < config.speedWindow) return const [];

    final sorted = [..._recentSpeeds]..sort();
    final median = sorted[sorted.length ~/ 2];
    final suppressed = median > config.maxWalkingSpeed;
    if (suppressed == _speedSuppressed) return const [];
    _speedSuppressed = suppressed;
    return [SpeedSuppressionChanged(fix.timestamp, active: suppressed)];
  }

  List<TriggerEvent> _checkGpsLost(DateTime now) {
    if (_gpsLost) return const [];
    final reference = _lastAcceptedAt ?? _referenceTime;
    if (reference == null || now.difference(reference) < config.gpsLostAfter) {
      return const [];
    }
    _gpsLost = true;
    for (final s in _stops) {
      if (s.status == StopStatus.candidate) s.status = StopStatus.approaching;
      s.resetCandidate();
    }
    return [GpsSignalLost(now)];
  }

  ActivationMode _effectiveMode(StopConfig stop) => switch (config.preference) {
    ActivationPreference.recommended => stop.mode,
    ActivationPreference.automatic => ActivationMode.automatic,
    ActivationPreference.alwaysConfirm => ActivationMode.semiAutomatic,
    ActivationPreference.manual => ActivationMode.manual,
  };

  int? _nextIndex() {
    for (var i = 0; i < _stops.length; i++) {
      final status = _stops[i].status;
      if (status.isOpen || status == StopStatus.awaitingConfirmation) return i;
    }
    return null;
  }

  _Role _roleOf(int index, int? next) {
    if (!sequential) return _Role.next;
    if (next == null) return _Role.ignored;
    if (index == next) return _Role.next;
    if (index > next && index <= next + config.outOfOrderLookahead) {
      return _Role.lookahead;
    }
    return _Role.ignored;
  }

  _StopRuntime _byId(String id) => _stops[_indexOf(id)];

  int _indexOf(String id) {
    final i = _stops.indexWhere((s) => s.config.id == id);
    if (i < 0) throw ArgumentError.value(id, 'stopId', 'parada desconocida');
    return i;
  }
}

enum _Role { next, lookahead, ignored }
