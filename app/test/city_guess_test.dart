// Elegir la ciudad por la ubicación: la tuya, o la más cercana con rutas,
// calculado en el móvil con el centro de cada ciudad del catálogo.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/content/catalog.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/services/location.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/controls.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeLocation;

// Puntos de prueba: el centro de cada ciudad según Wikipedia y un sitio lejos.
const _cordoba = GeoPoint(37.8847, -4.7792); // Mezquita-Catedral
const _granada = GeoPoint(37.1773, -3.5986);
const _barcelona = GeoPoint(41.3874, 2.1686);

final _places = StopPlaces.parse(
  jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
      as Map<String, Object?>,
);

Future<AppState> _state({MemoryStorage? storage, FakeLocation? location}) async {
  final state = AppState(storage: storage ?? MemoryStorage(), location: location ?? FakeLocation());
  final catalog = loadRealCatalog();
  await state.load(
    catalog: () async => catalog,
    route: (entry) async => loadRealRoute(entry.scripts!),
    places: (_) async => _places,
  );
  // La ubicación se mira sin esperar a nada más: basta con dejar correr las
  // tareas pendientes (en las pruebas de pantalla el reloj está parado).
  for (var i = 0; i < 20; i++) {
    await Future<void>.value();
  }
  return state;
}

Widget _app(AppState state) => MediaQuery(
  data: const MediaQueryData(size: Size(390, 844)),
  child: AppScope(
    state: state,
    child: MaterialApp(theme: buildLightTheme(), home: const AppShell()),
  ),
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Un catálogo de prueba con dos ciudades activas y una por venir.
Catalog _twoCities() {
  City active(String id, GeoPoint center) => City(
    ref: CityRef(id: id, name: id, region: '', status: CityStatus.active, center: center),
    tagline: '',
    routes: const [],
  );
  final cordoba = active('cordoba', const GeoPoint(37.89, -4.78));
  final sevilla = active('sevilla', const GeoPoint(37.3886, -5.995));
  const granada = CityRef(
    id: 'granada',
    name: 'granada',
    region: '',
    status: CityStatus.proposed,
    center: GeoPoint(37.175, -3.6),
  );
  return Catalog(
    topics: const [],
    cities: [cordoba.ref, sevilla.ref, granada],
    loaded: {'cordoba': cordoba, 'sevilla': sevilla},
  );
}

void main() {
  final catalog = loadRealCatalog();

  group('ciudad más cercana', () {
    test('todas las ciudades del catálogo tienen centro', () {
      for (final c in catalog.cities) {
        expect(c.center, isNotNull, reason: c.id);
      }
    });

    test('en Córdoba, Córdoba, sin aviso', () {
      final guess = CityGuess.of(catalog, _cordoba)!;
      expect(guess.city.id, 'cordoba');
      expect(guess.inCity, isTrue);
      expect(guess.upcoming, isNull);
    });

    test('en Granada, que aún no tiene rutas, la más cercana con rutas', () {
      final guess = CityGuess.of(catalog, _granada)!;
      expect(guess.city.id, 'cordoba');
      expect(guess.inCity, isFalse);
      expect(guess.upcoming?.id, 'granada');
      // Unos 130 km en línea recta entre los dos centros.
      expect(guess.km, inInclusiveRange(120, 140));
      expect(guess.roundedKm % 10, 0);
    });

    test('lejos de todas, la más cercana con rutas y ninguna por venir', () {
      final guess = CityGuess.of(catalog, _barcelona)!;
      expect(guess.city.id, 'cordoba');
      expect(guess.upcoming, isNull);
      expect(guess.km, greaterThan(500));
    });

    test('con varias ciudades activas, gana la más cercana', () {
      final two = _twoCities();
      expect(CityGuess.of(two, const GeoPoint(37.39, -5.99))!.city.id, 'sevilla');
      expect(CityGuess.of(two, _cordoba)!.city.id, 'cordoba');
      // Desde Granada está más cerca Córdoba que Sevilla.
      expect(CityGuess.of(two, _granada)!.city.id, 'cordoba');
    });
  });

  group('al abrir la app', () {
    test('con el permiso ya dado, enseña la ciudad más cercana sin preguntar', () async {
      final location = FakeLocation()..position = _granada;
      final state = await _state(location: location);
      expect(location.asked, 0);
      expect(state.cityGuess?.upcoming?.id, 'granada');
      expect(state.city?.id, 'cordoba');
      expect(state.cityChosen, isFalse);
    });

    test('sin permiso no pregunta ni mira la ubicación', () async {
      final location = FakeLocation(access: LocationAccess.denied)..position = _granada;
      final state = await _state(location: location);
      expect(location.asked, 0);
      expect(state.cityGuess, isNull);
      expect(state.city?.id, 'cordoba');
    });

    test('la ciudad elegida a mano se guarda y la ubicación no la cambia', () async {
      final storage = MemoryStorage();
      final first = await _state(storage: storage);
      await first.selectCity('cordoba');
      expect(storage.city, 'cordoba');

      final location = FakeLocation()..position = _granada;
      final again = await _state(storage: storage, location: location);
      expect(again.cityChosen, isTrue);
      expect(again.cityGuess, isNull);
    });

    test('«Usar mi ubicación» deja de usar la ciudad guardada', () async {
      final storage = MemoryStorage()..city = 'cordoba';
      final location = FakeLocation()..position = _granada;
      final state = await _state(storage: storage, location: location);
      final (access, guess) = await state.locateCity(ask: true);
      expect(access, LocationAccess.granted);
      expect(guess?.city.id, 'cordoba');
      expect(state.cityChosen, isFalse);
      expect(storage.city, isNull);
    });
  });

  group('pantalla', () {
    testWidgets('lejos de la ciudad, un aviso dice cuál es la más cercana', (tester) async {
      _phone(tester);
      final location = FakeLocation()..position = _granada;
      await tester.pumpWidget(_app(await _state(location: location)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Granada llegará pronto'), findsOneWidget);
      expect(find.textContaining('a unos 130 km'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar el aviso'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Granada llegará pronto'), findsNothing);
    });

    testWidgets('en la ciudad no hay aviso', (tester) async {
      _phone(tester);
      final location = FakeLocation()..position = _cordoba;
      await tester.pumpWidget(_app(await _state(location: location)));
      await tester.pumpAndSettle();
      expect(find.textContaining('llegará pronto'), findsNothing);
      expect(find.textContaining('más cercana es'), findsNothing);
    });

    testWidgets('«Usar mi ubicación» pide permiso y, si se niega, no insiste', (tester) async {
      _phone(tester);
      final location = FakeLocation(
        access: LocationAccess.denied,
        afterAsking: LocationAccess.denied,
      )..position = _granada;
      await tester.pumpWidget(_app(await _state(location: location)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CityPill));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar mi ubicación'));
      await tester.pumpAndSettle();
      expect(location.asked, 1);
      expect(find.textContaining('Sin permiso de ubicación'), findsOneWidget);
      expect(find.text('Abrir ajustes'), findsNothing);
      expect(find.text('ciudades'), findsOneWidget, reason: 'la lista sigue abierta');
    });

    testWidgets('«Usar mi ubicación» con permiso cierra la lista y avisa', (tester) async {
      _phone(tester);
      final location = FakeLocation(access: LocationAccess.denied)..position = _granada;
      await tester.pumpWidget(_app(await _state(location: location)));
      await tester.pumpAndSettle();
      expect(find.textContaining('llegará pronto'), findsNothing);
      await tester.tap(find.byType(CityPill));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar mi ubicación'));
      await tester.pumpAndSettle();
      expect(find.text('ciudades'), findsNothing);
      expect(find.textContaining('Granada llegará pronto'), findsOneWidget);
    });

    testWidgets('con la ubicación apagada, ofrece abrir los ajustes', (tester) async {
      _phone(tester);
      final location = FakeLocation(access: LocationAccess.serviceDisabled);
      await tester.pumpWidget(_app(await _state(location: location)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CityPill));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar mi ubicación'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ubicación del móvil está apagada'), findsOneWidget);
      await tester.tap(find.text('Abrir ajustes'));
      expect(location.opened, [LocationAccess.serviceDisabled]);
    });
  });
}
