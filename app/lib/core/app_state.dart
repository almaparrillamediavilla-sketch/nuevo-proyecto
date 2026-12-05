import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'content/catalog.dart';
import 'content/models.dart';
import 'content/recordings.dart';
import 'services/storage.dart';

/// Estado compartido por las pestañas: la ruta cargada y lo guardado en el
/// móvil (puntos marcados y sellos).
class AppState extends ChangeNotifier {
  AppState({required this.storage});

  final AppStorage storage;

  Catalog catalog = Catalog.empty;

  /// Ciudad elegida en Explorar (la primera activa si no se ha elegido).
  String? cityId;

  /// Ruta jugable (el piloto R1).
  RouteContent? route;
  Recordings recordings = Recordings.empty;
  Object? loadError;
  Map<String, GeoPoint> points = {};
  Map<String, DateTime> stamps = {};

  City? get city {
    final active = catalog.activeCities;
    if (active.isEmpty) return null;
    return active.firstWhere((c) => c.id == cityId, orElse: () => active.first);
  }

  /// Entrada del catálogo de la ruta que se puede recorrer.
  RouteEntry? get playableEntry {
    for (final c in catalog.activeCities) {
      for (final r in c.routes) {
        if (r.playable) return r;
      }
    }
    return null;
  }

  void selectCity(String id) {
    cityId = id;
    notifyListeners();
  }

  Future<void> load(
    Future<RouteContent> Function() loader, {
    Future<Catalog> Function()? catalog,
    Future<Recordings> Function(RouteContent route)? recordings,
  }) async {
    try {
      if (catalog != null) this.catalog = await catalog();
      final r = route = await loader();
      if (recordings != null) {
        // Sin grabaciones, la ruta se lee con la voz del móvil.
        this.recordings = await recordings(r).catchError((_) => Recordings.empty);
      }
      await refresh();
    } catch (e) {
      loadError = e;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    points = await storage.loadPoints();
    stamps = await storage.loadStamps();
    notifyListeners();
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
