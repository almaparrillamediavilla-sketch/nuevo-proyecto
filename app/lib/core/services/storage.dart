import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trigger_engine/trigger_engine.dart';

/// Lo que la app guarda en el móvil. No hay servidor ni cuenta (ADR-002).
abstract interface class AppStorage {
  /// Borra los puntos que guardaban las versiones anteriores (hasta la
  /// 0.15) al llegar a una parada. La app ya no guarda posiciones.
  Future<void> clearPoints();

  /// Sellos del pasaporte: parada y fecha en que se escuchó.
  Future<Map<String, DateTime>> loadStamps();
  Future<void> addStamp(String stopId, DateTime at);

  /// Cromos en color del álbum: parada y fecha en que se escuchó estando
  /// allí (el GPS detectó la llegada). Solo eso: nunca dónde estaba el móvil.
  Future<Map<String, DateTime>> loadCromos();
  Future<void> addCromo(String stopId, DateTime at);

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

  /// Nivel más alto del pasaporte en cada ciudad (id → 0 a 5), para no
  /// bajar cuando llegan rutas nuevas; null si aún no se ha guardado nunca.
  Future<Map<String, int>?> loadLevels();
  Future<void> saveLevels(Map<String, int> ranks);

  /// Lo ya visto en el álbum: cada cromo o pegatina y cómo estaba cuando se
  /// vio (`sketch`, `color`, `earned`), para marcar lo nuevo; null si aún no
  /// se ha guardado nunca.
  Future<Map<String, String>?> loadSeen();
  Future<void> saveSeen(Map<String, String> seen);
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
  static const _levelsKey = 'passport.levels';
  static const _cromosKey = 'passport.cromos';
  static const _seenKey = 'passport.seen';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<void> clearPoints() async => (await _prefs).remove(_pointsKey);

  @override
  Future<Map<String, DateTime>> loadStamps() => _loadDated(_stampsKey);

  @override
  Future<void> addStamp(String stopId, DateTime at) => _addDated(_stampsKey, stopId, at);

  @override
  Future<Map<String, DateTime>> loadCromos() => _loadDated(_cromosKey);

  @override
  Future<void> addCromo(String stopId, DateTime at) => _addDated(_cromosKey, stopId, at);

  Future<Map<String, DateTime>> _loadDated(String key) async {
    final raw = (await _prefs).getString(key);
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return {for (final e in map.entries) e.key: DateTime.parse(e.value as String)};
  }

  /// Guarda la primera fecha de cada parada; las siguientes no la cambian.
  Future<void> _addDated(String key, String stopId, DateTime at) async {
    final dated = await _loadDated(key);
    if (dated.containsKey(stopId)) return;
    dated[stopId] = at;
    await (await _prefs).setString(
      key,
      jsonEncode({for (final e in dated.entries) e.key: e.value.toIso8601String()}),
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
  Future<Map<String, int>?> loadLevels() async {
    final raw = (await _prefs).getString(_levelsKey);
    if (raw == null) return null;
    return {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
        if (e.value case final int rank) e.key: rank,
    };
  }

  @override
  Future<void> saveLevels(Map<String, int> ranks) async =>
      (await _prefs).setString(_levelsKey, jsonEncode(ranks));

  @override
  Future<Map<String, String>?> loadSeen() async {
    final raw = (await _prefs).getString(_seenKey);
    if (raw == null) return null;
    return {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
        if (e.value case final String state) e.key: state,
    };
  }

  @override
  Future<void> saveSeen(Map<String, String> seen) async =>
      (await _prefs).setString(_seenKey, jsonEncode(seen));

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
  /// Puntos guardados por una versión anterior.
  final points = <String, GeoPoint>{};
  final stamps = <String, DateTime>{};
  final cromos = <String, DateTime>{};
  final custom = <Map<String, Object?>>[];
  final bookmarks = <String>[];
  String? theme;
  bool? autoStart;
  String? city;
  Map<String, int>? levels;
  Map<String, String>? seen;

  /// Las pruebas empiezan con la intro ya vista; las de la intro
  /// lo ponen a false.
  bool welcomeSeen = true;

  @override
  Future<void> clearPoints() async => points.clear();

  @override
  Future<Map<String, DateTime>> loadStamps() async => Map.of(stamps);

  @override
  Future<void> addStamp(String stopId, DateTime at) async => stamps.putIfAbsent(stopId, () => at);

  @override
  Future<Map<String, DateTime>> loadCromos() async => Map.of(cromos);

  @override
  Future<void> addCromo(String stopId, DateTime at) async => cromos.putIfAbsent(stopId, () => at);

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

  @override
  Future<Map<String, int>?> loadLevels() async => levels == null ? null : Map.of(levels!);

  @override
  Future<void> saveLevels(Map<String, int> ranks) async => levels = Map.of(ranks);

  @override
  Future<Map<String, String>?> loadSeen() async => seen == null ? null : Map.of(seen!);

  @override
  Future<void> saveSeen(Map<String, String> value) async => seen = Map.of(value);
}
