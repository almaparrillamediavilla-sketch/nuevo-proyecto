import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trigger_engine/trigger_engine.dart';

/// Lo que la app guarda en el móvil. No hay servidor ni cuenta (ADR-002).
abstract interface class AppStorage {
  /// Puntos de vista marcados con «Ya estoy aquí», por parada.
  Future<Map<String, GeoPoint>> loadPoints();
  Future<void> savePoint(String stopId, GeoPoint point);
  Future<void> clearPoints();

  /// Sellos del pasaporte: parada y fecha en que se escuchó.
  Future<Map<String, DateTime>> loadStamps();
  Future<void> addStamp(String stopId, DateTime at);
}

class PrefsStorage implements AppStorage {
  static const _pointsKey = 'r1.points';
  static const _stampsKey = 'r1.stamps';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<Map<String, GeoPoint>> loadPoints() async {
    final raw = (await _prefs).getString(_pointsKey);
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return {
      for (final e in map.entries)
        e.key: GeoPoint.fromJson((e.value as Map).cast<String, Object?>()),
    };
  }

  @override
  Future<void> savePoint(String stopId, GeoPoint point) async {
    final points = await loadPoints();
    points[stopId] = point;
    await (await _prefs).setString(
      _pointsKey,
      jsonEncode({for (final e in points.entries) e.key: e.value.toJson()}),
    );
  }

  @override
  Future<void> clearPoints() async => (await _prefs).remove(_pointsKey);

  @override
  Future<Map<String, DateTime>> loadStamps() async {
    final raw = (await _prefs).getString(_stampsKey);
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return {for (final e in map.entries) e.key: DateTime.parse(e.value as String)};
  }

  @override
  Future<void> addStamp(String stopId, DateTime at) async {
    final stamps = await loadStamps();
    stamps.putIfAbsent(stopId, () => at);
    await (await _prefs).setString(
      _stampsKey,
      jsonEncode({
        for (final e in stamps.entries) e.key: e.value.toIso8601String(),
      }),
    );
  }
}

/// Almacén en memoria, para pruebas.
class MemoryStorage implements AppStorage {
  final points = <String, GeoPoint>{};
  final stamps = <String, DateTime>{};

  @override
  Future<Map<String, GeoPoint>> loadPoints() async => Map.of(points);

  @override
  Future<void> savePoint(String stopId, GeoPoint point) async =>
      points[stopId] = point;

  @override
  Future<void> clearPoints() async => points.clear();

  @override
  Future<Map<String, DateTime>> loadStamps() async => Map.of(stamps);

  @override
  Future<void> addStamp(String stopId, DateTime at) async =>
      stamps.putIfAbsent(stopId, () => at);
}
