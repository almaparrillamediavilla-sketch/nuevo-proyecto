import 'package:flutter_test/flutter_test.dart';
import 'package:gps_lab/main.dart';
import 'package:gps_lab/src/session_controller.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'fakes.dart';

void main() {
  late FakeLocationSource location;
  late MemoryLabStorage storage;
  late SessionController controller;

  setUp(() {
    location = FakeLocationSource();
    storage = MemoryLabStorage();
    controller = SessionController(
      locationSource: location,
      batterySource: FakeBatterySource(),
      storage: storage,
    );
  });

  testWidgets('sin puntos, avisa en lugar de grabar', (tester) async {
    await tester.pumpWidget(GpsLabApp(controller: controller));
    expect(find.text('GPS Lab'), findsOneWidget);
    expect(find.textContaining('No hay puntos'), findsOneWidget);

    await tester.tap(find.text('Iniciar grabación'));
    await tester.pump();
    expect(find.textContaining('al menos un punto'), findsOneWidget);
    expect(controller.isRecording, isFalse);
  });

  testWidgets('inicia y detiene una grabación', (tester) async {
    await controller.addStop(
      StopConfig(
        id: 'a',
        title: 'Puerta de prueba',
        position: const GeoPoint(37.88, -4.78),
      ),
    );
    await tester.pumpWidget(GpsLabApp(controller: controller));
    expect(find.text('Puerta de prueba'), findsOneWidget);

    await tester.tap(find.text('Iniciar grabación'));
    await tester.pumpAndSettle();
    expect(controller.isRecording, isTrue);
    expect(find.text('Detener'), findsOneWidget);
    expect(find.text('Estoy en Puerta de prueba'), findsOneWidget);

    await tester.tap(find.text('Detener'));
    await tester.pumpAndSettle();
    expect(controller.isRecording, isFalse);
    expect(storage.sinks.single.closed, isTrue);
    expect(location.isListening, isFalse);
  });
}
