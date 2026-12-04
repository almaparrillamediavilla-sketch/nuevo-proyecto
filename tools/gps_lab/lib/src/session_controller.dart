import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'services.dart';

/// Entrada del registro de eventos visible en pantalla.
class LogEntry {
  LogEntry(this.at, this.message, {this.important = false});

  final DateTime at;
  final String message;
  final bool important;
}

/// Tipo de aviso háptico que la interfaz debe producir.
enum LabFeedback { approach, needsConfirmation, activated, warning }

/// Estado y lógica de una sesión de grabación de campo.
///
/// No depende de widgets: la interfaz escucha con `ListenableBuilder` y las
/// pruebas usan fuentes simuladas.
class SessionController extends ChangeNotifier {
  SessionController({
    required this.locationSource,
    required this.batterySource,
    required this.storage,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LocationSource locationSource;
  final BatterySource batterySource;
  final LabStorage storage;
  final DateTime Function() _clock;

  /// La interfaz se suscribe para vibrar o sonar.
  void Function(LabFeedback feedback)? onFeedback;

  List<StopConfig> _stops = [];
  List<StopConfig> get stops => List.unmodifiable(_stops);

  GpsProfile profile = GpsProfile.precise;
  ActivationPreference preference = ActivationPreference.recommended;

  TriggerEngine? _engine;
  TraceSink? _sink;
  StreamSubscription<LocationFix>? _subscription;
  Timer? _ticker;
  Timer? _batteryTimer;

  bool get isRecording => _sink != null;
  DateTime? startedAt;
  LocationFix? lastFix;
  int totalFixes = 0;
  int acceptedFixes = 0;
  int? batteryLevel;
  String? currentTraceName;
  String? errorMessage;

  final List<LogEntry> log = [];

  bool get gpsLost => _engine?.gpsLost ?? false;
  bool get speedSuppressed => _engine?.speedSuppressed ?? false;
  String? get nextStopId => _engine?.nextStopId;

  StopStatus? statusOf(String stopId) => _engine?.statusOf(stopId);
  double? distanceTo(String stopId) {
    final engineDistance = _engine?.distanceTo(stopId);
    if (engineDistance != null) return engineDistance;
    final fix = lastFix;
    final stop = _stops.where((s) => s.id == stopId).firstOrNull;
    if (fix == null || stop == null) return null;
    return fix.position.distanceTo(stop.position);
  }

  Future<void> loadStops() async {
    _stops = await storage.loadStops();
    notifyListeners();
  }

  Future<void> replaceStops(List<StopConfig> stops) async {
    _ensureIdle();
    _stops = [...stops];
    await storage.saveStops(_stops);
    notifyListeners();
  }

  Future<void> addStop(StopConfig stop) => replaceStops([..._stops, stop]);

  Future<void> removeStop(String id) =>
      replaceStops(_stops.where((s) => s.id != id).toList());

  /// Inicia la grabación. Devuelve `false` y rellena [errorMessage] si no hay
  /// permisos o puntos.
  Future<bool> start() async {
    if (isRecording) return true;
    errorMessage = null;
    if (_stops.isEmpty) {
      errorMessage = 'Añade al menos un punto de prueba antes de grabar.';
      notifyListeners();
      return false;
    }
    final access = await locationSource.ensureAccess();
    if (access != LocationAccess.granted) {
      errorMessage = switch (access) {
        LocationAccess.serviceDisabled => 'Activa la ubicación del teléfono.',
        LocationAccess.deniedForever =>
          'El permiso de ubicación está bloqueado: actívalo en Ajustes.',
        _ => 'Hace falta el permiso de ubicación para grabar.',
      };
      notifyListeners();
      return false;
    }

    final now = _clock().toUtc();
    final config = TriggerConfig(preference: preference);
    _engine = TriggerEngine(stops: _stops, config: config);
    _sink = await storage.createTrace(now);
    currentTraceName = _sink!.name;
    startedAt = now;
    lastFix = null;
    totalFixes = 0;
    acceptedFixes = 0;
    log.clear();

    _sink!.write(
      TraceMeta(
        startedAt: now,
        stops: _stops,
        device: defaultTargetPlatform.name,
        settings: {...profile.toJson(), 'engine': config.toJson()},
      ),
    );
    _addLog('Grabación iniciada (${profile.label}).', important: true);

    _subscription = locationSource
        .positions(profile)
        .listen(_onFix, onError: _onLocationError);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    await _recordBattery();
    _batteryTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _recordBattery(),
    );
    notifyListeners();
    return true;
  }

  /// Detiene la grabación y cierra el archivo.
  Future<void> stop() async {
    if (!isRecording) return;
    await _recordBattery();
    await _subscription?.cancel();
    _ticker?.cancel();
    _batteryTimer?.cancel();
    _subscription = null;
    _ticker = null;
    _batteryTimer = null;
    _addLog('Grabación detenida.', important: true);
    final sink = _sink!;
    _sink = null;
    await sink.close();
    notifyListeners();
  }

  /// Verdad de campo: la persona que prueba está en el punto de vista.
  void markHere(String stopId) {
    if (!isRecording) return;
    final now = _clock().toUtc();
    _sink!.write(TraceMarker(now, stopId));
    _addLog('Marcador «estoy aquí» en ${_title(stopId)}.', important: true);
    notifyListeners();
  }

  void addNote(String text) {
    if (!isRecording || text.trim().isEmpty) return;
    final now = _clock().toUtc();
    _sink!.write(TraceNote(now, text.trim()));
    _addLog('Nota: ${text.trim()}');
    notifyListeners();
  }

  void confirm(String stopId) =>
      _handle(_engine?.confirmArrival(stopId, _clock().toUtc()) ?? const []);

  void activateManually(String stopId) =>
      _handle(_engine?.manualArrival(stopId, _clock().toUtc()) ?? const []);

  void skip(String stopId) =>
      _handle(_engine?.skip(stopId, _clock().toUtc()) ?? const []);

  /// Captura un punto promediando posiciones durante [window].
  Future<GeoPoint?> capturePosition({
    Duration window = const Duration(seconds: 15),
  }) async {
    final access = await locationSource.ensureAccess();
    if (access != LocationAccess.granted) return null;
    final samples = <LocationFix>[];
    final sub = locationSource
        .positions(GpsProfile.precise)
        .listen(samples.add, onError: (_) {});
    await Future<void>.delayed(window);
    await sub.cancel();
    return averagePosition(samples);
  }

  // ---------------------------------------------------------------------

  void _onFix(LocationFix fix) {
    if (!isRecording) return;
    totalFixes++;
    if (fix.accuracy <= _engine!.config.maxAccuracy) acceptedFixes++;
    lastFix = fix;
    _sink!.write(TraceFix(fix));
    _handle(_engine!.process(fix));
    notifyListeners();
  }

  void _onTick() {
    if (!isRecording) return;
    _handle(_engine!.tick(_clock().toUtc()));
    notifyListeners();
  }

  void _onLocationError(Object error) {
    _addLog('Error de ubicación: $error', important: true);
    onFeedback?.call(LabFeedback.warning);
    notifyListeners();
  }

  void _handle(List<TriggerEvent> events) {
    final queue = [...events];
    while (queue.isNotEmpty) {
      final event = queue.removeAt(0);
      _sink?.write(TraceLiveEvent(event.at, event.toJson()));
      switch (event) {
        case ApproachingStop(:final stopId, :final distance):
          _addLog('Aproximación a ${_title(stopId)} (${distance.round()} m).');
          onFeedback?.call(LabFeedback.approach);
        case ArrivalNeedsConfirmation(:final stopId):
          _addLog('Llegada a ${_title(stopId)}: confirmar.', important: true);
          onFeedback?.call(LabFeedback.needsConfirmation);
        case StopActivated(:final stopId, :final cause, :final at):
          _addLog(
            'ACTIVADA ${_title(stopId)} (${_causeLabel(cause)}).',
            important: true,
          );
          onFeedback?.call(LabFeedback.activated);
          // En la prueba no hay audio: el episodio termina al instante para
          // que la siguiente parada pase a ser la siguiente.
          queue.addAll(_engine!.complete(stopId, at));
        case OutOfOrderArrival(:final stopId):
          _addLog(
            'Llegada fuera de orden a ${_title(stopId)}.',
            important: true,
          );
          onFeedback?.call(LabFeedback.warning);
        case StopCompleted():
          break;
        case StopSkipped(:final stopId):
          _addLog('Saltada ${_title(stopId)}.');
        case GpsSignalLost():
          _addLog('Señal GPS perdida.', important: true);
          onFeedback?.call(LabFeedback.warning);
        case GpsSignalRecovered():
          _addLog('Señal GPS recuperada.');
        case SpeedSuppressionChanged(:final active):
          _addLog(
            active
                ? 'Velocidad alta: activaciones en pausa.'
                : 'Velocidad normal.',
          );
      }
    }
    notifyListeners();
  }

  Future<void> _recordBattery() async {
    final level = await batterySource.level();
    if (level == null) return;
    batteryLevel = level;
    _sink?.write(TraceBattery(_clock().toUtc(), level));
  }

  void _addLog(String message, {bool important = false}) {
    log.insert(0, LogEntry(_clock(), message, important: important));
    if (log.length > 200) log.removeLast();
  }

  void _ensureIdle() {
    if (isRecording) {
      throw StateError('No se pueden cambiar los puntos durante la grabación.');
    }
  }

  String _title(String stopId) =>
      _stops.where((s) => s.id == stopId).firstOrNull?.title ?? stopId;

  static String _causeLabel(ActivationCause cause) => switch (cause) {
    ActivationCause.automatic => 'automática',
    ActivationCause.confirmed => 'confirmada',
    ActivationCause.manual => 'manual',
  };

  @override
  void dispose() {
    _subscription?.cancel();
    _ticker?.cancel();
    _batteryTimer?.cancel();
    unawaited(_sink?.close());
    super.dispose();
  }
}
