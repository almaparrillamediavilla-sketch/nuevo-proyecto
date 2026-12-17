// Bienvenida de la primera vez y movimiento: se ve una vez, se puede saltar
// o volver a ver desde Ajustes, y las animaciones terminan solas y respetan
// «quitar animaciones».
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/motion.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:ruta_app/features/welcome/welcome_page.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeLocation;

Future<AppState> _state(MemoryStorage storage) async {
  final state = AppState(storage: storage, location: FakeLocation());
  final catalog = loadRealCatalog();
  final places = StopPlaces.parse(
    jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
        as Map<String, Object?>,
  );
  await state.load(
    catalog: () async => catalog,
    route: (entry) async => loadRealRoute(entry.scripts!),
    places: (_) async => places,
  );
  return state;
}

Widget _app(AppState state, {bool reduceMotion = false}) => MediaQuery(
  data: MediaQueryData(size: const Size(390, 900), disableAnimations: reduceMotion),
  child: AppScope(
    state: state,
    child: MaterialApp(theme: buildLightTheme(), home: const AppShell()),
  ),
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('bienvenida de la primera vez', () {
    testWidgets('sale la primera vez y, al terminarla, no vuelve a salir', (tester) async {
      _phone(tester);
      final storage = MemoryStorage()..welcomeSeen = false;
      final state = await _state(storage);
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      expect(find.text('ANDA, MIRA, ESCUCHA'), findsOneWidget);
      expect(find.text('Crear mi ruta'), findsNothing, reason: 'todavía no se ve la app');

      // Las cinco páginas: qué es, en qué se distingue, cómo funciona una
      // ruta, las pestañas y el pasaporte.
      for (final title in [
        'HISTORIAS, NO FECHAS',
        'GUARDA EL MÓVIL Y CAMINA',
        'ENCUENTRA TU RUTA',
        'CADA PARADA, UN SELLO',
      ]) {
        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Saltar').hitTestable(), findsNothing, reason: 'en la última no hace falta');
      await tester.tap(find.text('Empezar a explorar'));
      await tester.pumpAndSettle();
      expect(find.text('Crear mi ruta'), findsOneWidget);
      expect(storage.welcomeSeen, isTrue);

      // Otra vez la app, otra vez desde el principio: ya no sale.
      final again = await _state(storage);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(again));
      await tester.pumpAndSettle();
      expect(find.text('ANDA, MIRA, ESCUCHA'), findsNothing);
      expect(find.text('Crear mi ruta'), findsOneWidget);
    });

    testWidgets('se puede saltar desde la primera página', (tester) async {
      _phone(tester);
      final storage = MemoryStorage()..welcomeSeen = false;
      await tester.pumpWidget(_app(await _state(storage)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      expect(find.text('Crear mi ruta'), findsOneWidget);
      expect(storage.welcomeSeen, isTrue);
    });

    testWidgets('no promete lo que la app no hace: cita temáticas y rutas del catálogo', (
      tester,
    ) async {
      _phone(tester);
      final storage = MemoryStorage()..welcomeSeen = false;
      final state = await _state(storage);
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      for (final t in state.catalog.topics) {
        expect(find.text(t.name.toUpperCase()), findsOneWidget, reason: t.name);
      }
      expect(
        find.text('En ${state.city!.name}, ${state.playableRoutes.length} rutas para empezar.'),
        findsOneWidget,
      );
    });

    testWidgets('se vuelve a ver desde Ajustes y «Saltar» vuelve a Ajustes', (tester) async {
      _phone(tester);
      final storage = MemoryStorage();
      await tester.pumpWidget(_app(await _state(storage)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver la bienvenida'));
      await tester.pumpAndSettle();
      expect(find.text('ANDA, MIRA, ESCUCHA'), findsOneWidget);
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      expect(find.text('Ver la bienvenida'), findsOneWidget);
    });

    testWidgets('con «quitar animaciones», todo se ve quieto desde el principio', (tester) async {
      _phone(tester);
      final storage = MemoryStorage()..welcomeSeen = false;
      await tester.pumpWidget(_app(await _state(storage), reduceMotion: true));
      await tester.pump();
      await tester.pump();
      expect(find.byType(WelcomePage), findsOneWidget);
      // Ningún sello a medio estampar: sin transparencias ni giros.
      expect(
        find.descendant(of: find.byType(StampIn), matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('movimiento', () {
    Widget host(Widget child, {bool reduce = false}) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: MaterialApp(home: Center(child: child)),
    );

    testWidgets('un sello se estampa y se queda quieto', (tester) async {
      await tester.pumpWidget(
        host(
          const StampIn(
            ink: Colors.red,
            delay: Duration(milliseconds: 100),
            child: SizedBox.square(dimension: 80),
          ),
        ),
      );
      final opacity = find.descendant(of: find.byType(StampIn), matching: find.byType(Opacity));
      expect(tester.widget<Opacity>(opacity).opacity, 0, reason: 'antes de caer, no se ve');
      await tester.pumpAndSettle();
      expect(opacity, findsNothing, reason: 'al final, el sello tal cual');
    });

    testWidgets('las ondas de llegada se apagan solas', (tester) async {
      await tester.pumpWidget(
        host(const PulseRings(color: Colors.purple, child: Icon(Icons.place))),
      );
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('con «quitar animaciones» no hay movimiento', (tester) async {
      await tester.pumpWidget(
        host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StampIn(child: SizedBox.square(dimension: 40)),
              PulseRings(color: Colors.purple, child: Icon(Icons.place)),
              RiseIn(child: Text('hola')),
            ],
          ),
          reduce: true,
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byType(Opacity), findsNothing);
    });

    test('parte de un camino: la mitad mide la mitad', () {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(100, 0)
        ..lineTo(100, 100);
      double length(Path p) => p.computeMetrics().fold(0.0, (s, m) => s + m.length);
      expect(length(partialPath(path, 0.5)), closeTo(100, 0.5));
      expect(length(partialPath(path, 0)), 0);
      expect(length(partialPath(path, 1)), closeTo(200, 0.5));
    });
  });
}
