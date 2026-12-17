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

  /// Rutas creadas con «Crear mi propia ruta», en JSON.
  Future<List<Map<String, Object?>>> loadCustomRoutes();
  Future<void> saveCustomRoutes(List<Map<String, Object?>> routes);

  /// Rutas del catálogo guardadas para hacerlas después, por id, la más
  /// reciente primero.
  Future<List<String>> loadBookmarks();
  Future<void> saveBookmarks(List<String> routeIds);

  /// Apariencia elegida: `system`, `light` o `dark`; null si no se ha elegido.
  Future<String?> loadThemeMode();
  Future<void> saveThemeMode(String mode);

  /// Si las paradas empiezan solas al llegar; null si no se ha elegido.
  Future<bool?> loadAutoStart();
  Future<void> saveAutoStart(bool value);

  /// Si ya se ha visto la intro de la primera vez.
  Future<bool> loadWelcomeSeen();
  Future<void> saveWelcomeSeen();

  /// Ciudad elegida a mano en la lista; null si no se ha elegido o si se
  /// prefiere la más cercana a la ubicación.
  Future<String?> loadCity();
  Future<void> saveCity(String? id);
}

class PrefsStorage implements AppStorage {
  static const _pointsKey = 'r1.points';
  static const _stampsKey = 'r1.stamps';
  static const _customKey = 'custom.routes';
  static const _themeKey = 'ui.theme';
  static const _bookmarksKey = 'routes.saved';
  static const _autoStartKey = 'tour.autoStart';
  static const _welcomeKey = 'ui.welcomeSeen';
  static const _cityKey = 'ui.city';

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
      jsonEncode({for (final e in stamps.entries) e.key: e.value.toIso8601String()}),
    );
  }

  @override
  Future<List<Map<String, Object?>>> loadCustomRoutes() async {
    final raw = (await _prefs).getString(_customKey);
    if (raw == null) return [];
    return [for (final r in jsonDecode(raw) as List) (r as Map).cast<String, Object?>()];
  }

  @override
  Future<void> saveCustomRoutes(List<Map<String, Object?>> routes) async =>
      (await _prefs).setString(_customKey, jsonEncode(routes));

  @override
  Future<String?> loadThemeMode() async => (await _prefs).getString(_themeKey);

  @override
  Future<void> saveThemeMode(String mode) async => (await _prefs).setString(_themeKey, mode);

  @override
  Future<List<String>> loadBookmarks() async =>
      (await _prefs).getStringList(_bookmarksKey) ?? const [];

  @override
  Future<void> saveBookmarks(List<String> routeIds) async =>
      (await _prefs).setStringList(_bookmarksKey, routeIds);

  @override
  Future<bool?> loadAutoStart() async => (await _prefs).getBool(_autoStartKey);

  @override
  Future<void> saveAutoStart(bool value) async => (await _prefs).setBool(_autoStartKey, value);

  @override
  Future<bool> loadWelcomeSeen() async => (await _prefs).getBool(_welcomeKey) ?? false;

  @override
  Future<void> saveWelcomeSeen() async => (await _prefs).setBool(_welcomeKey, true);

  @override
  Future<String?> loadCity() async => (await _prefs).getString(_cityKey);

  @override
  Future<void> saveCity(String? id) async {
    final prefs = await _prefs;
    if (id == null) {
      await prefs.remove(_cityKey);
    } else {
      await prefs.setString(_cityKey, id);
    }
  }
}

/// Almacén en memoria, para pruebas.
class MemoryStorage implements AppStorage {
  final points = <String, GeoPoint>{};
  final stamps = <String, DateTime>{};
  final custom = <Map<String, Object?>>[];
  final bookmarks = <String>[];
  String? theme;
  bool? autoStart;
  String? city;

  /// Las pruebas empiezan con la intro ya vista; las de la intro
  /// lo ponen a false.
  bool welcomeSeen = true;

  @override
  Future<Map<String, GeoPoint>> loadPoints() async => Map.of(points);

  @override
  Future<void> savePoint(String stopId, GeoPoint point) async => points[stopId] = point;

  @override
  Future<void> clearPoints() async => points.clear();

  @override
  Future<Map<String, DateTime>> loadStamps() async => Map.of(stamps);

  @override
  Future<void> addStamp(String stopId, DateTime at) async => stamps.putIfAbsent(stopId, () => at);

  @override
  Future<List<Map<String, Object?>>> loadCustomRoutes() async => List.of(custom);

  @override
  Future<void> saveCustomRoutes(List<Map<String, Object?>> routes) async => custom
    ..clear()
    ..addAll(routes);

  @override
  Future<String?> loadThemeMode() async => theme;

  @override
  Future<void> saveThemeMode(String mode) async => theme = mode;

  @override
  Future<List<String>> loadBookmarks() async => List.of(bookmarks);

  @override
  Future<void> saveBookmarks(List<String> routeIds) async => bookmarks
    ..clear()
    ..addAll(routeIds);

  @override
  Future<bool?> loadAutoStart() async => autoStart;

  @override
  Future<void> saveAutoStart(bool value) async => autoStart = value;

  @override
  Future<bool> loadWelcomeSeen() async => welcomeSeen;

  @override
  Future<void> saveWelcomeSeen() async => welcomeSeen = true;

  @override
  Future<String?> loadCity() async => city;

  @override
  Future<void> saveCity(String? id) async => city = id;
}
