import 'dart:async';
import 'dart:io';

import 'package:gps_lab/src/services.dart';
import 'package:trigger_engine/trigger_engine.dart';

class FakeLocationSource implements LocationSource {
  FakeLocationSource({this.access = LocationAccess.granted});

  LocationAccess access;
  StreamController<LocationFix>? _controller;
  GpsProfile? requestedProfile;

  bool get isListening => _controller != null;

  void emit(LocationFix fix) => _controller?.add(fix);
  void fail(Object error) => _controller?.addError(error);

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Stream<LocationFix> positions(GpsProfile profile) {
    requestedProfile = profile;
    // Un controlador por suscripción, como el flujo de geolocator. `onCancel`
    // devuelve un Future de la zona actual: con un controlador «broadcast»,
    // `cancel()` devuelve un Future de la zona raíz que nunca se completa
    // bajo el reloj simulado de `testWidgets`.
    final controller = StreamController<LocationFix>();
    controller.onCancel = () {
      if (identical(_controller, controller)) _controller = null;
      return Future<void>.value();
    };
    return (_controller = controller).stream;
  }
}

class FakeBatterySource implements BatterySource {
  int? value = 90;

  @override
  Future<int?> level() async => value;
}

class MemoryTraceSink implements TraceSink {
  final records = <TraceRecord>[];
  bool closed = false;

  @override
  String get name => 'memoria.jsonl';

  @override
  void write(TraceRecord record) {
    if (closed) throw StateError('Escritura tras cerrar la traza.');
    records.add(record);
  }

  @override
  Future<void> close() async => closed = true;

  /// La traza tal como quedaría en disco (JSON Lines), para leerla de nuevo.
  String encode() => records.map((r) => '${r.encode()}\n').join();
}

class MemoryLabStorage implements LabStorage {
  final sinks = <MemoryTraceSink>[];
  List<StopConfig> saved = [];

  @override
  Future<TraceSink> createTrace(DateTime startedAt) async {
    final sink = MemoryTraceSink();
    sinks.add(sink);
    return sink;
  }

  @override
  Future<List<File>> listTraces() async => [];

  @override
  Future<List<StopConfig>> loadStops() async => [...saved];

  @override
  Future<void> saveStops(List<StopConfig> stops) async => saved = [...stops];
}
