import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'content/catalog.dart';
import 'content/models.dart';
import 'content/photos.dart';
import 'content/recordings.dart';
import 'services/storage.dart';

/// Una ruta que se puede recorrer, con sus guiones y grabaciones.
class LoadedRoute {
  const LoadedRoute({
    required this.entry,
    required this.content,
    this.recordings = Recordings.empty,
  });

  final RouteEntry entry;
  final RouteContent content;
  final Recordings recordings;

  /// Cuánta voz grabada tiene la ruta, para decirlo en su ficha.
  String get voiceNote {
    if (recordings.isEmpty) return 'todavía no hay voz grabada; la lee la voz del propio móvil.';
    if (recordings.complete) return 'toda la ruta tiene voz grabada, provisional.';
    final total = Recordings.blocksOf(content).length;
    final done = total - recordings.skipped.length;
    return 'hay voz grabada en $done de $total partes; el resto lo lee la voz del propio móvil.';
  }
}

/// Estado compartido por las pestañas: el catálogo, las rutas cargadas y lo
/// guardado en el móvil (puntos marcados y sellos).
class AppState extends ChangeNotifier {
  AppState({required this.storage});

  final AppStorage storage;

  Catalog catalog = Catalog.empty;
  PhotoIndex photos = PhotoIndex.empty;

  /// Ciudad elegida en Explorar (la primera activa si no se ha elegido).
  String? cityId;

  /// Rutas que se pueden recorrer, por id del catálogo.
  Map<String, LoadedRoute> routes = {};

  /// Rutas que no se pudieron cargar y por qué.
  Map<String, Object> routeErrors = {};
  bool loaded = false;
  Object? loadError;
  Map<String, GeoPoint> points = {};
  Map<String, DateTime> stamps = {};

  City? get city {
    final active = catalog.activeCities;
    if (active.isEmpty) return null;
    return active.firstWhere((c) => c.id == cityId, orElse: () => active.first);
  }

  /// Rutas cargadas, en el orden del catálogo.
  List<LoadedRoute> get playableRoutes => [for (final e in catalog.playable) ?routes[e.id]];

  /// Primera ruta que se puede recorrer (la destacada).
  RouteEntry? get playableEntry => playableRoutes.firstOrNull?.entry;

  LoadedRoute? routeOf(RouteEntry entry) => routes[entry.id];

  void selectCity(String id) {
    cityId = id;
    notifyListeners();
  }

  Future<void> load({
    required Future<Catalog> Function() catalog,
    required Future<RouteContent> Function(RouteEntry entry) route,
    Future<Recordings> Function(RouteContent route)? recordings,
    Future<PhotoIndex> Function()? photos,
  }) async {
    try {
      this.catalog = await catalog();
      if (photos != null) this.photos = await photos();
      for (final entry in this.catalog.playable) {
        try {
          final content = await route(entry);
          // Sin grabaciones, la ruta se lee con la voz del móvil.
          final recorded = recordings == null
              ? Recordings.empty
              : await recordings(content).catchError((_) => Recordings.empty);
          routes[entry.id] = LoadedRoute(entry: entry, content: content, recordings: recorded);
        } catch (e) {
          routeErrors[entry.id] = e;
          debugPrint('No se pudo cargar ${entry.id}: $e');
        }
      }
      if (routes.isEmpty && routeErrors.isNotEmpty) loadError = routeErrors.values.first;
      loaded = true;
      await refresh();
    } catch (e) {
      loadError = e;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    points = _migrate(await storage.loadPoints());
    stamps = _migrate(await storage.loadStamps());
    notifyListeners();
  }

  /// Hasta la versión 0.3 solo había una ruta y las paradas se guardaban sin
  /// la carpeta de la ruta.
  static Map<String, T> _migrate<T>(Map<String, T> raw) {
    final out = <String, T>{};
    for (final e in raw.entries) {
      if (!e.key.contains('/')) out['pilot-r1/${e.key}'] = e.value;
    }
    for (final e in raw.entries) {
      if (e.key.contains('/')) out[e.key] = e.value;
    }
    return out;
  }

  Future<void> clearPoints() async {
    await storage.clearPoints();
    await refresh();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
