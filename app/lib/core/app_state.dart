import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'content/models.dart';
import 'services/storage.dart';

/// Estado compartido por las pestañas: la ruta cargada y lo guardado en el
/// móvil (puntos marcados y sellos).
class AppState extends ChangeNotifier {
  AppState({required this.storage});

  final AppStorage storage;

  RouteContent? route;
  Object? loadError;
  Map<String, GeoPoint> points = {};
  Map<String, DateTime> stamps = {};

  Future<void> load(Future<RouteContent> Function() loader) async {
    try {
      route = await loader();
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
