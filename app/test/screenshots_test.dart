// Capturas de las pantallas para revisarlas a ojo. Solo se ejecuta con
// SCREENSHOTS_DIR definido:
//   SCREENSHOTS_DIR=/ruta flutter test test/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/content/catalog.dart';
import 'package:ruta_app/core/content/content_repository.dart';
import 'package:ruta_app/core/content/photos.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/routing/route_builder.dart';
import 'package:ruta_app/core/services/location.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:ruta_app/features/create/create_route_page.dart';
import 'package:ruta_app/features/route_detail/route_detail_page.dart';
import 'package:ruta_app/features/route_detail/route_preview_page.dart';
import 'package:ruta_app/features/route_player/tour_controller.dart';
import 'package:ruta_app/features/route_player/tour_page.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeFeedback, FakeLocation, FakeNarrator;

final _dir = Platform.environment['SCREENSHOTS_DIR'];

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('ArchivoCondensada', [
    'assets/fonts/ArchivoExtraCondensed-700.ttf',
    'assets/fonts/ArchivoExtraCondensed-900.ttf',
  ]);
  await load('Archivo', [
    'assets/fonts/Archivo-400.ttf',
    'assets/fonts/Archivo-600.ttf',
    'assets/fonts/Archivo-800.ttf',
  ]);
  await load('SpaceMono', ['assets/fonts/SpaceMono-400.ttf', 'assets/fonts/SpaceMono-700.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/home/user/sdk/flutter';
  await load('MaterialIcons', [
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

void main() {
  final route = loadRealRoute();
  final catalog = loadRealCatalog();
  final t0 = DateTime(2026, 12, 6, 18, 30);

  setUpAll(_loadFonts);

  Future<void> shot(WidgetTester tester, String name) async {
    // Las fotos se decodifican fuera del reloj falso de los tests.
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 50));
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<AppState> appState({bool withProgress = false}) async {
    final storage = MemoryStorage();
    if (withProgress) {
      storage.stamps['pilot-r1/01-torre-de-la-malmuerta'] = t0;
      storage.stamps['pilot-r1/02-plaza-de-capuchinos'] = t0;
      storage.points['pilot-r1/01-torre-de-la-malmuerta'] = const GeoPoint(37.8890, -4.7740);
    }
    final state = AppState(storage: storage);
    await state.load(
      catalog: () async => catalog,
      route: (entry) async => loadRealRoute(entry.scripts!),
      photos: () async => PhotoIndex.parse(
        jsonDecode(File('../content/photos/photos.json').readAsStringSync())
            as Map<String, Object?>,
        dir: ContentRepository.photosDir,
      ),
      places: (_) async => StopPlaces.parse(
        jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
            as Map<String, Object?>,
      ),
    );
    return state;
  }

  Widget frame(AppState state, Widget child, {bool dark = false}) => RepaintBoundary(
    key: const Key('shot'),
    child: AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: child,
      ),
    ),
  );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('pestañas', (tester) async {
    phone(tester);
    final state = await appState(withProgress: true);
    await tester.pumpWidget(frame(state, const AppShell()));
    await shot(tester, '01-explorar');
    for (final (i, offset) in [(1, 700.0), (2, 700.0), (3, 700.0), (4, 900.0), (5, 900.0)]) {
      await tester.drag(find.byType(ListView).first, Offset(0, -offset));
      await tester.pumpAndSettle();
      await shot(tester, '01-explorar-$i');
    }
    for (final (tab, name) in [
      ('Mapa', '07-mapa'),
      ('Mis rutas', '08-mis-rutas'),
      ('Pasaporte', '09-pasaporte'),
    ]) {
      await tester.tap(find.byTooltip(tab));
      await tester.pumpAndSettle();
      await shot(tester, name);
    }
  }, skip: _dir == null);

  testWidgets('pasaporte lleno', (tester) async {
    phone(tester);
    final state = await appState();
    for (final r in state.playableRoutes) {
      for (final s in r.content.stops) {
        await state.storage.addStamp(s.id, t0);
      }
    }
    await state.refresh();
    await tester.pumpWidget(frame(state, const AppShell()));
    await tester.tap(find.byTooltip('Pasaporte'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await shot(tester, '10-pasaporte-lleno-$i');
      await tester.drag(find.byType(ListView).first, const Offset(0, -1400));
      await tester.pumpAndSettle();
    }
  }, skip: _dir == null);

  testWidgets('crear ruta', (tester) async {
    phone(tester);
    final state = await appState(withProgress: true);
    await tester.pumpWidget(frame(state, const CreateRoutePage()));
    await tester.pumpAndSettle();
    await shot(tester, '11-crear');
    await tester.tap(find.text('Misterio'));
    await tester.tap(find.text('90 min'));
    await tester.tap(find.text('Desde un sitio'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await shot(tester, '11-crear-1');
    await tester.tap(find.text('Crear ruta'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await shot(tester, '12-propuesta-$i');
      await tester.drag(find.byType(ListView).first, const Offset(0, -650));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(state.customRoutes, hasLength(1));
    await tester.tap(find.text('Añadir otra historia'));
    await tester.pumpAndSettle();
    await shot(tester, '13-anadir');
    await tester.tap(
      find
          .descendant(of: find.byType(DraggableScrollableSheet), matching: find.byIcon(Icons.add))
          .first,
    );
    await tester.pumpAndSettle();
    await shot(tester, '13-anadida');
    await tester.pumpWidget(frame(state, const AppShell()));
    await tester.tap(find.byTooltip('Mis rutas'));
    await tester.pumpAndSettle();
    await shot(tester, '14-mis-rutas-creadas');
  }, skip: _dir == null);

  testWidgets('modo oscuro', (tester) async {
    phone(tester);
    final state = await appState(withProgress: true);
    for (final s in state.playableRoutes.take(3).expand((r) => r.content.stops)) {
      await state.storage.addStamp(s.id, t0);
    }
    await state.refresh();
    await tester.pumpWidget(frame(state, const AppShell(), dark: true));
    await shot(tester, '20-oscuro-explorar');
    for (final (i, offset) in [(1, 700.0), (2, 1400.0), (3, 2400.0)]) {
      await tester.drag(find.byType(ListView).first, Offset(0, -offset));
      await tester.pumpAndSettle();
      await shot(tester, '20-oscuro-explorar-$i');
    }
    for (final (tab, name) in [
      ('Mapa', '21-oscuro-mapa'),
      ('Mis rutas', '22-oscuro-mis-rutas'),
      ('Pasaporte', '23-oscuro-pasaporte'),
    ]) {
      await tester.tap(find.byTooltip(tab));
      await tester.pumpAndSettle();
      await shot(tester, name);
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -2600));
    await tester.pumpAndSettle();
    await shot(tester, '23-oscuro-pasaporte-1');
    await tester.tap(find.byTooltip('Mis rutas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Apariencia'));
    await tester.pumpAndSettle();
    await shot(tester, '24-oscuro-apariencia');
    await tester.tap(find.text('Siempre oscuro'));
    await tester.pumpAndSettle();
    expect(state.themeMode.value, ThemeMode.dark);
    expect(await state.storage.loadThemeMode(), 'dark');
    await tester.tapAt(const Offset(20, 20)); // cierra la hoja
    await tester.pumpAndSettle();
    expect(find.text('apariencia'), findsNothing);

    await tester.pumpWidget(
      frame(state, RouteDetailPage(route: state.playableRoutes.first), dark: true),
    );
    await tester.pumpAndSettle();
    await shot(tester, '25-oscuro-ficha');
    final preparing = catalog.loaded['cordoba']!.routes.firstWhere(
      (e) => e.status != RouteStatus.available,
      orElse: () => catalog.loaded['cordoba']!.routes.first,
    );
    await tester.pumpWidget(frame(state, RoutePreviewPage(entry: preparing), dark: true));
    await tester.pumpAndSettle();
    await shot(tester, '26-oscuro-en-preparacion');
    await tester.pumpWidget(frame(state, const CreateRoutePage(), dark: true));
    await tester.pumpAndSettle();
    await shot(tester, '27-oscuro-crear');
    await tester.tap(find.text('Desde un sitio'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear ruta'));
    await tester.pumpAndSettle();
    await shot(tester, '28-oscuro-propuesta');
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await shot(tester, '28-oscuro-propuesta-1');
  }, skip: _dir == null);

  testWidgets('ver la ruta', (tester) async {
    phone(tester);
    final state = await appState(withProgress: true);
    for (final dark in [false, true]) {
      final tag = dark ? '-oscuro' : '';
      for (final (i, r) in state.playableRoutes.take(3).indexed) {
        await tester.pumpWidget(frame(state, RouteDetailPage(route: r), dark: dark));
        await tester.pumpAndSettle();
        if (i == 0) {
          await tester.dragUntilVisible(
            find.text('El recorrido'),
            find.byType(CustomScrollView),
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
          await shot(tester, '30-ficha-recorrido$tag');
        }
        await tester.tap(find.widgetWithText(OutlinedButton, 'Ver la ruta'));
        await tester.pumpAndSettle();
        await shot(tester, '31-ver-la-ruta-$i$tag');
        if (i == 0) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -600));
          await tester.pumpAndSettle();
          await shot(tester, '31-ver-la-ruta-$i-b$tag');
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(
        frame(
          state,
          CreateRoutePage(
            initial: RouteRequest(
              minutes: 120,
              start: state.places.of('ciudad-1236/03-sinagoga'),
              startLabel: 'la Sinagoga',
            ),
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '32-propuesta-plano$tag');
      await tester.tap(find.text('Ver la ruta'));
      await tester.pumpAndSettle();
      await shot(tester, '33-ver-tu-ruta$tag');
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await shot(tester, '33-ver-tu-ruta-b$tag');
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  }, skip: _dir == null);

  testWidgets('ficha de ruta en preparación', (tester) async {
    phone(tester);
    final state = await appState();
    final cordoba = catalog.loaded['cordoba']!;
    for (final id in ['cor.exp.cronica-negra', 'cor.exp.corduba-qurtuba']) {
      final entry = cordoba.routes.firstWhere((r) => r.id == id);
      await tester.pumpWidget(frame(state, RoutePreviewPage(entry: entry)));
      await shot(tester, '10-${id.split('.').last}');
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await shot(tester, '10-${id.split('.').last}-b');
    }
  }, skip: _dir == null);

  testWidgets('ficha', (tester) async {
    phone(tester);
    final state = await appState(withProgress: true);
    await tester.pumpWidget(frame(state, RouteDetailPage(route: state.playableRoutes.first)));
    await shot(tester, '02-ficha');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pumpAndSettle();
    await shot(tester, '02b-ficha-paradas');
  }, skip: _dir == null);

  testWidgets('llegada con el punto aproximado', (tester) async {
    phone(tester);
    final state = await appState();
    final narrator = FakeNarrator(autoComplete: false);
    final location = FakeLocation();
    var now = t0;
    final c = TourController(
      route: route,
      narrator: narrator,
      location: location,
      storage: state.storage,
      feedback: FakeFeedback(),
      places: state.places,
      clock: () => now,
      paragraphGap: Duration.zero,
      segmentGap: Duration.zero,
    );
    await tester.pumpWidget(
      frame(state, TourPage(route: state.playableRoutes.first, controller: c)),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    while (c.phase == TourPhase.intro) {
      c.nextPart();
    }
    final torre = state.places.of(c.targetStop.id)!;
    Future<void> at(double meters, int seconds) async {
      now = t0.add(Duration(seconds: seconds));
      location.controller.add(
        GpsReading(LocationFix(position: torre.offset(meters, 200), accuracy: 6, timestamp: now)),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }

    await at(320, 0);
    await shot(tester, '15-tramo-aproximado');
    await at(40, 200);
    await at(38, 202);
    expect(c.phase, TourPhase.arrived);
    await shot(tester, '16-ya-estas-cerca');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  }, skip: _dir == null);

  testWidgets('recorrido', (tester) async {
    phone(tester);
    final state = await appState();
    final narrator = FakeNarrator(autoComplete: false);
    final location = FakeLocation();
    final now = t0;
    final c = TourController(
      route: route,
      narrator: narrator,
      location: location,
      storage: state.storage,
      feedback: FakeFeedback(),
      clock: () => now,
      paragraphGap: Duration.zero,
      segmentGap: Duration.zero,
    );
    await tester.pumpWidget(
      frame(state, TourPage(route: state.playableRoutes.first, controller: c)),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    narrator.progress!(68);
    await shot(tester, '03-presentacion');

    c.nextPart();
    await tester.pump();
    await shot(tester, '05-tramo-sin-marcar');

    await tester.runAsync(c.iAmHere);
    c.nextPart();
    c.nextPart();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    narrator.finishCurrent();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    narrator.progress!(40);
    await tester.pump();
    await shot(tester, '04-parada');

    void finishContent() {
      final p = c.phase;
      while (c.phase == p && c.content.isNotEmpty) {
        c.nextPart();
      }
    }

    finishContent(); // parada 1
    await tester.runAsync(c.iAmHere);
    finishContent(); // parada 2
    await tester.runAsync(c.iAmHere);
    finishContent(); // parada 3
    await tester.pump();
    await shot(tester, '06-opcional');

    c.chooseOptional(false);
    finishContent(); // cierre
    await tester.pump();
    await shot(tester, '06b-final');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  }, skip: _dir == null);

  testWidgets('llegada con confirmación', (tester) async {
    phone(tester);
    final state = await appState();
    const torre = GeoPoint(37.8890, -4.7740);
    await state.storage.savePoint('pilot-r1/01-torre-de-la-malmuerta', torre);
    final narrator = FakeNarrator(autoComplete: false);
    final location = FakeLocation();
    var now = t0;
    final c = TourController(
      route: route,
      narrator: narrator,
      location: location,
      storage: state.storage,
      feedback: FakeFeedback(),
      clock: () => now,
      paragraphGap: Duration.zero,
      segmentGap: Duration.zero,
    );
    await tester.pumpWidget(
      frame(state, TourPage(route: state.playableRoutes.first, controller: c)),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    c.nextPart();
    for (final (m, s) in [(150.0, 0), (60.0, 60)]) {
      now = t0.add(Duration(seconds: s));
      location.controller.add(
        GpsReading(
          LocationFix(position: torre.offset(m, 200), accuracy: 5, timestamp: now),
          heading: 20,
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pump();
    await shot(tester, '05c-tramo-cerca');
    for (final (m, s) in [(5.0, 100), (4.0, 102)]) {
      now = t0.add(Duration(seconds: s));
      location.controller.add(
        GpsReading(LocationFix(position: torre.offset(m, 200), accuracy: 5, timestamp: now)),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pump();
    await shot(tester, '05d-llegada');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  }, skip: _dir == null);
}
