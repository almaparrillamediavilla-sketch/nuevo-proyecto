import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'content/models.dart';
import 'content/recordings.dart';
import 'services/storage.dart';

/// Estado compartido por las pestañas: la ruta cargada y lo guardado en el
/// móvil (puntos marcados y sellos).
class AppState extends ChangeNotifier {
  AppState({required this.storage});

  final AppStorage storage;

  RouteContent? route;
  Recordings recordings = Recordings.empty;
  Object? loadError;
  Map<String, GeoPoint> points = {};
  Map<String, DateTime> stamps = {};

  Future<void> load(
    Future<RouteContent> Function() loader, {
    Future<Recordings> Function(RouteContent route)? recordings,
  }) async {
    try {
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
