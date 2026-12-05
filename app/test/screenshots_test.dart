// Capturas de las pantallas para revisarlas a ojo. Solo se ejecuta con
// SCREENSHOTS_DIR definido:
//   SCREENSHOTS_DIR=/ruta flutter test test/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/services/location.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:ruta_app/features/route_detail/route_detail_page.dart';
import 'package:ruta_app/features/route_player/tour_controller.dart';
import 'package:ruta_app/features/route_player/tour_page.dart';
import 'package:trigger_engine/trigger_engine.dart';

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

  await load('Fraunces', ['assets/fonts/Fraunces-400.ttf', 'assets/fonts/Fraunces-600.ttf']);
  await load('Atkinson', [
    'assets/fonts/AtkinsonHyperlegibleNext-400.ttf',
    'assets/fonts/AtkinsonHyperlegibleNext-600.ttf',
    'assets/fonts/AtkinsonHyperlegibleNext-700.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/home/user/sdk/flutter';
  await load('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

void main() {
  final route = loadRealRoute();
  final t0 = DateTime(2026, 12, 6, 18, 30);

  setUpAll(_loadFonts);

  Future<void> shot(WidgetTester tester, String name) async {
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
      storage.stamps['01-torre-de-la-malmuerta'] = t0;
      storage.stamps['02-plaza-de-capuchinos'] = t0;
      storage.points['01-torre-de-la-malmuerta'] = const GeoPoint(37.8890, -4.7740);
    }
    final state = AppState(storage: storage);
    await state.load(() async => route);
    return state;
  }

  Widget frame(AppState state, Widget child) => RepaintBoundary(
    key: const Key('shot'),
    child: AppScope(
      state: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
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
    for (final (i, name) in [(1, '07-mapa'), (2, '08-mis-rutas'), (3, '09-pasaporte')]) {
      await tester.tap(find.byType(NavigationDestination).at(i));
      await tester.pumpAndSettle();
      await shot(tester, name);
    }
  }, skip: _dir == null);

  testWidgets('ficha', (tester) async {
    phone(tester);
    final state = await appState(withProgress: true);
    await tester.pumpWidget(frame(state, const RouteDetailPage()));
    await shot(tester, '02-ficha');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pumpAndSettle();
    await shot(tester, '02b-ficha-paradas');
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
    await tester.pumpWidget(frame(state, TourPage(controller: c)));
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
    await state.storage.savePoint('01-torre-de-la-malmuerta', torre);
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
    await tester.pumpWidget(frame(state, TourPage(controller: c)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    c.nextPart();
    for (final (m, s) in [(150.0, 0), (60.0, 60)]) {
      now = t0.add(Duration(seconds: s));
      location.controller.add(GpsReading(
        LocationFix(position: torre.offset(m, 200), accuracy: 5, timestamp: now),
        heading: 20,
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pump();
    await shot(tester, '05c-tramo-cerca');
    for (final (m, s) in [(5.0, 100), (4.0, 102)]) {
      now = t0.add(Duration(seconds: s));
      location.controller.add(GpsReading(
        LocationFix(position: torre.offset(m, 200), accuracy: 5, timestamp: now),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pump();
    await shot(tester, '05d-llegada');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  }, skip: _dir == null);
}
