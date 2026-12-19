import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trigger_engine/trigger_engine.dart';

/// Perfil de captura GPS.
enum GpsProfile {
  /// Máxima fidelidad para la prueba: una posición por segundo, sin filtro.
  precise(
    label: 'Máxima precisión (1 s)',
    distanceFilter: 0,
    intervalSeconds: 1,
  ),

  /// Aproximación a un modo de ahorro: medir batería y retrasos.
  saver(label: 'Ahorro (filtro 10 m)', distanceFilter: 10, intervalSeconds: 5);

  const GpsProfile({
    required this.label,
    required this.distanceFilter,
    required this.intervalSeconds,
  });

  final String label;
  final int distanceFilter;
  final int intervalSeconds;

  Map<String, Object?> toJson() => {
    'profile': name,
    'distanceFilter': distanceFilter,
    'intervalSeconds': intervalSeconds,
  };
}

/// Resultado de pedir permisos de ubicación.
enum LocationAccess { granted, serviceDisabled, denied, deniedForever }

/// Fuente de posiciones (real o simulada en pruebas).
abstract interface class LocationSource {
  Future<LocationAccess> ensureAccess();
  Stream<LocationFix> positions(GpsProfile profile);
}

/// Implementación con `geolocator`. En Android usa un servicio en primer plano
/// con notificación, de modo que sigue grabando con la pantalla apagada sin
/// pedir el permiso de ubicación «siempre».
class GeolocatorLocationSource implements LocationSource {
  @override
  Future<LocationAccess> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.whileInUse ||
      LocationPermission.always => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Stream<LocationFix> positions(GpsProfile profile) {
    final settings = Platform.isAndroid
        ? AndroidSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: profile.distanceFilter,
            intervalDuration: Duration(seconds: profile.intervalSeconds),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'GPS Lab está grabando',
              notificationText: 'Grabando la traza del recorrido de prueba.',
              notificationChannelName: 'Grabación de trazas',
              enableWakeLock: true,
              setOngoing: true,
            ),
          )
        : LocationSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: profile.distanceFilter,
          );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (p) => LocationFix(
        position: GeoPoint(p.latitude, p.longitude),
        accuracy: p.accuracy,
        speed: p.speed >= 0 ? p.speed : null,
        timestamp: p.timestamp.toUtc(),
      ),
    );
  }
}

/// Nivel de batería.
abstract interface class BatterySource {
  Future<int?> level();
}

class PlusBatterySource implements BatterySource {
  final _battery = Battery();

  @override
  Future<int?> level() async {
    try {
      return await _battery.batteryLevel;
    } catch (_) {
      return null;
    }
  }
}

/// Destino de los registros de una traza.
abstract interface class TraceSink {
  String get name;
  void write(TraceRecord record);
  Future<void> close();
}

/// Almacén de trazas y de los puntos de prueba.
abstract interface class LabStorage {
  Future<TraceSink> createTrace(DateTime startedAt);
  Future<List<File>> listTraces();
  Future<List<StopConfig>> loadStops();
  Future<void> saveStops(List<StopConfig> stops);
}

class FileLabStorage implements LabStorage {
  Future<Directory> _dir(String name) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$name');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<TraceSink> createTrace(DateTime startedAt) async {
    final dir = await _dir('trazas');
    final name = 'traza_${_stamp(startedAt.toLocal())}.jsonl';
    return _FileTraceSink(File('${dir.path}/$name'));
  }

  @override
  Future<List<File>> listTraces() async {
    final dir = await _dir('trazas');
    final files = dir.listSync().whereType<File>().toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  @override
  Future<List<StopConfig>> loadStops() async {
    final file = File('${(await _dir('puntos')).path}/puntos.json');
    if (!file.existsSync()) return [];
    return parseStops(await file.readAsString());
  }

  @override
  Future<void> saveStops(List<StopConfig> stops) async {
    final file = File('${(await _dir('puntos')).path}/puntos.json');
    await file.writeAsString(encodeStops(stops));
  }
}

class _FileTraceSink implements TraceSink {
  _FileTraceSink(this.file) : _sink = file.openWrite(mode: FileMode.append);

  final File file;
  final IOSink _sink;

  @override
  String get name => file.path;

  @override
  void write(TraceRecord record) => _sink.writeln(record.encode());

  @override
  Future<void> close() async {
    await _sink.flush();
    await _sink.close();
  }
}

/// Lee una lista de puntos en JSON: una lista de objetos
/// `{"id","title","lat","lon","arrivalRadius","approachRadius","mode"}`.
List<StopConfig> parseStops(String json) {
  final decoded = jsonDecode(json);
  if (decoded is! List) {
    throw const FormatException('Se esperaba una lista JSON de puntos.');
  }
  return [
    for (final item in decoded)
      StopConfig.fromJson((item as Map).cast<String, Object?>()),
  ];
}

String encodeStops(List<StopConfig> stops) =>
    const JsonEncoder.withIndent('  ')
        .convert([for (final s in stops) s.toJson()]);

/// Media ponderada (peso 1/precisión²) de posiciones aceptables, para marcar
/// un punto de prueba con más exactitud que una única lectura.
GeoPoint? averagePosition(List<LocationFix> fixes, {double maxAccuracy = 30}) {
  final good = fixes.where((f) => f.accuracy > 0 && f.accuracy <= maxAccuracy);
  if (good.isEmpty) return null;
  var sumW = 0.0, lat = 0.0, lon = 0.0;
  for (final f in good) {
    final w = 1 / (f.accuracy * f.accuracy);
    sumW += w;
    lat += f.position.latitude * w;
    lon += f.position.longitude * w;
  }
  return GeoPoint(lat / sumW, lon / sumW);
}

String _stamp(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}_'
      '${two(t.hour)}${two(t.minute)}${two(t.second)}';
}
