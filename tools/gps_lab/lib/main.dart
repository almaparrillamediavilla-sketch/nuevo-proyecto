import 'package:material_ui/material_ui.dart';

import 'src/services.dart';
import 'src/session_controller.dart';
import 'src/ui/home_page.dart';

/// GPS Lab: herramienta de la Fase 0.5 para medir el GPS en las calles de
/// Córdoba y probar el motor de activación. No es la app del producto.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = SessionController(
    locationSource: GeolocatorLocationSource(),
    batterySource: PlusBatterySource(),
    storage: FileLabStorage(),
  );
  controller.loadStops();
  runApp(GpsLabApp(controller: controller));
}

class GpsLabApp extends StatelessWidget {
  const GpsLabApp({super.key, required this.controller});

  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPS Lab',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFA8432F)),
      ),
      home: HomePage(controller: controller),
    );
  }
}
