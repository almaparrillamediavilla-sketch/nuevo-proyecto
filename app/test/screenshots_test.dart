// Capturas de las pantallas para revisarlas a ojo. Solo se ejecuta con
// SCREENSHOTS_DIR definido:
//   SCREENSHOTS_DIR=/ruta flutter test test/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/album.dart';
import 'package:ruta_app/core/collection.dart' show passportLevels;
import 'package:ruta_app/core/content/catalog.dart';
import 'package:ruta_app/core/content/content_repository.dart';
import 'package:ruta_app/core/content/intro.dart';
import 'package:ruta_app/core/content/photos.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/routing/route_builder.dart';
import 'package:ruta_app/core/services/intro_player.dart';
import 'package:ruta_app/core/services/location.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/controls.dart';
import 'package:ruta_app/core/ui/cromo.dart';
import 'package:ruta_app/core/ui/sticker_shape.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:ruta_app/features/create/create_route_page.dart';
import 'package:ruta_app/features/route_detail/route_detail_page.dart';
import 'package:ruta_app/features/route_detail/route_preview_page.dart';
import 'package:ruta_app/features/route_player/tour_controller.dart';
import 'package:ruta_app/features/route_player/tour_page.dart';
import 'package:ruta_app/features/welcome/welcome_page.dart';
import 'package:trigger_engine/trigger_engine.dart';

import 'album_test.dart' show realAlbumArt;
import 'city_map_test.dart' show placesWithMap;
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
      for (final e in find.byType(DieCutSticker).evaluate()) {
        await precacheImage(AssetImage((e.widget as DieCutSticker).asset), e);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<AppState> appState({bool withProgress = false, LocationSource? location}) async {
    final storage = MemoryStorage();
    if (withProgress) {
      storage.stamps['pilot-r1/01-torre-de-la-malmuerta'] = t0;
      storage.stamps['pilot-r1/02-plaza-de-capuchinos'] = t0;
      // La primera, escuchada allí: su cromo, en color.
      storage.cromos['pilot-r1/01-torre-de-la-malmuerta'] = t0;
    }
    final state = AppState(storage: storage, location: location ?? FakeLocation());
    await state.load(
      catalog: () async => catalog,
      route: (entry) async => loadRealRoute(entry.scripts!),
      photos: () async => PhotoIndex.parse(
        jsonDecode(File('../content/photos/photos.json').readAsStringSync())
            as Map<String, Object?>,
        dir: ContentRepository.photosDir,
      ),
      places: (_) async => placesWithMap,
      albumArt: (_) async => realAlbumArt,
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

  /// Estado de quien ya ha usado la app: una ruta a medias, otra terminada y
  /// dos guardadas.
  Future<AppState> usedState() async {
    final state = await appState(withProgress: true);
    final done = state.playableRoutes[3];
    for (final s in done.content.stops) {
      await state.storage.addStamp(s.id, t0.subtract(const Duration(days: 2)));
    }
    await state.storage.saveBookmarks([
      state.playableRoutes[5].entry.id,
      state.playableRoutes[9].entry.id,
    ]);
    await state.refresh();
    return state;
  }

  for (final dark in [false, true]) {
    final tag = dark ? '-oscuro' : '';
    testWidgets('pestañas$tag', (tester) async {
      phone(tester);
      final state = await usedState();
      await tester.pumpWidget(frame(state, const AppShell(), dark: dark));
      await tester.pumpAndSettle();
      await shot(tester, '01-explorar$tag');
      for (final i in [1, 2, 3]) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -650));
        await tester.pumpAndSettle();
        await shot(tester, '01-explorar-$i$tag');
      }
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'malmuerta');
      await tester.pumpAndSettle();
      await shot(tester, '02-explorar-busqueda$tag');
      await tester.enterText(find.byType(TextField).first, 'zzz');
      await tester.pumpAndSettle();
      await shot(tester, '02-explorar-sin-resultados$tag');
      await tester.tap(find.text('Ver todas las rutas'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Hasta 20 min'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.tap(find.text('Misterio').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hasta 20 min'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      await shot(tester, '02-explorar-filtros$tag');
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.tap(find.byType(CityPill));
      await tester.pumpAndSettle();
      await shot(tester, '03-ciudades$tag');
      Navigator.of(tester.element(find.text('ciudades'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      await shot(tester, '07-lugares$tag');
      await tester.drag(find.byType(ListView).first, const Offset(0, -560));
      await tester.pumpAndSettle();
      await shot(tester, '07-lugares-lista$tag');
      await tester.tap(find.text('Torre de la Malmuerta'));
      await tester.pumpAndSettle();
      await shot(tester, '07-lugares-abierta$tag');
      Navigator.of(tester.element(find.text('Abrir en la app de mapas'))).pop();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'corredera');
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -420));
      await tester.pumpAndSettle();
      await shot(tester, '07-lugares-busqueda$tag');
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();

      await tester.tap(find.text('Mis rutas'));
      await tester.pumpAndSettle();
      await shot(tester, '08-mis-rutas-en-curso$tag');
      for (final (seg, name) in [
        ('Guardadas', 'guardadas'),
        ('Creadas', 'creadas-vacio'),
        ('Terminadas', 'terminadas'),
      ]) {
        await tester.tap(find.text(seg));
        await tester.pumpAndSettle();
        await shot(tester, '08-mis-rutas-$name$tag');
      }

      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await shot(tester, '09-pasaporte$tag');
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await shot(tester, '09-pasaporte-1$tag');
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await shot(tester, '09-pasaporte-2$tag');
      final r1 = state.playableRoutes.firstWhere((r) => r.content.key == 'pilot-r1');
      final done = state.playableRoutes[3];
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Abrir el álbum'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await shot(tester, '09-pasaporte-album$tag');
      await tester.tap(find.text('Abrir el álbum'));
      await tester.pumpAndSettle();
      // La portada, con lo nuevo: la ruta terminada hace dos días.
      await shot(tester, '09-album-portada$tag');
      await tester.tap(find.textContaining('${done.entry.title} · '));
      await tester.pumpAndSettle();
      await shot(tester, '09-album-nuevo$tag');
      // Desde la portada, página a página: una de cada temática, con su
      // escena, y la de la ruta a medias con sus cromos.
      final album = state.albumOf(state.collection().cityOf('cordoba')!);
      final count = album.pages.length + 2;
      for (var i = 0; i < 40 && find.text('1 / $count').evaluate().isEmpty; i++) {
        await tester.tap(find.byTooltip('Página anterior'));
        await tester.pumpAndSettle();
      }
      final topics = <String>{};
      for (final page in album.pages) {
        await tester.tap(find.byTooltip('Página siguiente'));
        await tester.pumpAndSettle();
        if (topics.add(page.seal.entry.topic.id)) {
          await shot(tester, '09-album-escena-${page.seal.entry.topic.id}$tag');
        }
        if (page.seal.content.key != r1.content.key) continue;
        // Un cromo en color, uno a lápiz y los huecos.
        await shot(tester, '09-album-pagina$tag');
        final scroll = find.byType(SingleChildScrollView).last;
        await tester.drag(scroll, const Offset(0, -600));
        await tester.pumpAndSettle();
        await shot(tester, '09-album-pagina-1$tag');
        await tester.drag(scroll, const Offset(0, 1200));
        await tester.pumpAndSettle();
        await tester.tap(find.text(r1.content.stops.first.title).first);
        await tester.pumpAndSettle();
        await shot(tester, '09-cromo$tag');
        // La torre sale en otras rutas: sus otras historias.
        await tester.drag(find.text('OTRAS HISTORIAS DE ESTE SITIO'), const Offset(0, -500));
        await tester.pumpAndSettle();
        await shot(tester, '09-cromo-otras$tag');
        Navigator.of(tester.element(find.text('Ver la ruta'))).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.text(r1.content.stops[1].title).first);
        await tester.pumpAndSettle();
        await shot(tester, '09-cromo-lapiz$tag');
        Navigator.of(tester.element(find.text('Ver la ruta'))).pop();
        await tester.pumpAndSettle();
      }
      for (var i = 0; i < 30 && find.text('PEGATINAS').evaluate().isEmpty; i++) {
        await tester.tap(find.byTooltip('Página siguiente'));
        await tester.pumpAndSettle();
      }
      await shot(tester, '09-album-pegatinas$tag');
      await tester.tap(find.text('Torre de la Malmuerta').first);
      await tester.pumpAndSettle();
      await shot(tester, '09-pegatina-sitio$tag');
      Navigator.of(tester.element(find.text('PEGATINA DE SITIO'))).pop();
      await tester.pumpAndSettle();
      await tester.drag(find.text('PEGATINAS'), const Offset(0, -700));
      await tester.pumpAndSettle();
      await shot(tester, '09-album-pegatinas-1$tag');
      await tester.drag(find.text('De temáticas'), const Offset(0, -500));
      await tester.pumpAndSettle();
      await shot(tester, '09-album-pegatinas-2$tag');
      await tester.tap(find.byTooltip('Cerrar el álbum'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await shot(tester, '09-ajustes$tag');
    }, skip: _dir == null);
  }

  for (final dark in [false, true]) {
    final tag = dark ? '-oscuro' : '';
    testWidgets('ciudad por la ubicación$tag', (tester) async {
      phone(tester);
      // En Granada, que aún no tiene rutas: se enseña la más cercana.
      final location = FakeLocation()..position = const GeoPoint(37.1773, -3.5986);
      final state = await appState(location: location);
      for (var i = 0; i < 20; i++) {
        await Future<void>.value();
      }
      await tester.pumpWidget(frame(state, const AppShell(), dark: dark));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -330));
      await tester.pumpAndSettle();
      await shot(tester, '03-ciudad-cercana$tag');
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CityPill));
      await tester.pumpAndSettle();
      await shot(tester, '03-ciudades-ubicacion$tag');
      Navigator.of(tester.element(find.text('ciudades'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Créditos de los mapas'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.tap(find.text('Créditos de los mapas'));
      await tester.pumpAndSettle();
      await shot(tester, '23-creditos-mapas$tag');
    }, skip: _dir == null);
  }

  for (final dark in [false, true]) {
    final tag = dark ? '-oscuro' : '';
    testWidgets('lugares cerca de ti$tag', (tester) async {
      phone(tester);
      // Cerca de la Torre de la Malmuerta.
      final location = FakeLocation()..position = const GeoPoint(37.8885, -4.7745);
      final state = await appState(location: location);
      await tester.pumpWidget(frame(state, const AppShell(), dark: dark));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -380));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerca de ti'));
      await tester.pumpAndSettle();
      await shot(tester, '07-lugares-cerca$tag');
    }, skip: _dir == null);
  }

  for (final dark in [false, true]) {
    final tag = dark ? '-oscuro' : '';
    testWidgets('niveles del pasaporte$tag', (tester) async {
      phone(tester);
      final state = await usedState();
      await tester.pumpWidget(frame(state, const AppShell(), dark: dark));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PASEANTE'));
      await tester.pumpAndSettle();
      await shot(tester, '11-niveles$tag');
    }, skip: _dir == null);
  }

  testWidgets('texto grande', (tester) async {
    phone(tester);
    final state = await usedState();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), textScaler: TextScaler.linear(1.6)),
        child: frame(state, const AppShell()),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, '40-grande-explorar');
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await shot(tester, '40-grande-explorar-1');
    for (final (tab, name) in [
      ('Lugares', '41-grande-lugares'),
      ('Mis rutas', '42-grande-mis-rutas'),
      ('Pasaporte', '43-grande-pasaporte'),
    ]) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      await shot(tester, name);
    }
  }, skip: _dir == null);

  for (final dark in [false, true]) {
    final tag = dark ? '-oscuro' : '';
    testWidgets('pasaporte lleno$tag', (tester) async {
      phone(tester);
      final state = await appState();
      for (final r in state.playableRoutes) {
        for (final (i, s) in r.content.stops.indexed) {
          await state.storage.addStamp(s.id, t0);
          // Unas escuchadas allí y otras desde otro sitio.
          if (i.isEven) await state.storage.addCromo(s.id, t0);
        }
      }
      await state.refresh();
      await tester.pumpWidget(frame(state, const AppShell(), dark: dark));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await shot(tester, '10-pasaporte-lleno-0$tag');
      for (final i in [1, 2]) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pumpAndSettle();
        await shot(tester, '10-pasaporte-lleno-$i$tag');
      }
      await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Abrir el álbum'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir el álbum'));
      await tester.pumpAndSettle();
      await shot(tester, '10-pasaporte-lleno-portada$tag');
      await tester.tap(find.textContaining('${state.playableRoutes.first.entry.title} · '));
      await tester.pumpAndSettle();
      await shot(tester, '10-pasaporte-lleno-ruta$tag');
      // Los acabados: una página con un cromo de plata, uno holográfico (a
      // lápiz, sin acabado todavía) y uno de oro; el de oro, en grande.
      // Pasa páginas hacia delante y, si llega al final, hacia atrás.
      Future<void> goTo(String title) async {
        for (final tip in ['Página siguiente', 'Página anterior']) {
          for (var i = 0; i < 40 && find.text(title).evaluate().isEmpty; i++) {
            final button = find.ancestor(
              of: find.byTooltip(tip),
              matching: find.byType(IconButton),
            );
            if (tester.widget<IconButton>(button).onPressed == null) break;
            await tester.tap(button);
            await tester.pumpAndSettle();
          }
        }
        expect(find.text(title), findsWidgets);
      }

      await goTo('Plaza de Capuchinos, de noche');
      await shot(tester, '10-acabados-pagina$tag');
      await tester.tap(find.text('Plaza de Capuchinos, de noche').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Es un cromo dorado'), findsOneWidget);
      await shot(tester, '10-acabados-oro$tag');
      Navigator.of(tester.element(find.text('Ver la ruta'))).pop();
      await tester.pumpAndSettle();
      await goTo('Paseo de la Victoria, donde estuvo la feria');
      await shot(tester, '10-acabados-purpurina$tag');
      // Las primeras ilustraciones de Flow: la página de «Misión Malmuerta»,
      // con un cromo a lápiz, y uno de sus cromos en grande.
      await goTo('Pista 3: quién pagó la torre');
      await shot(tester, '10-flow-pagina$tag');
      await tester.tap(find.text('Pista 3: quién pagó la torre').first);
      await tester.pumpAndSettle();
      await shot(tester, '10-flow-cromo$tag');
      Navigator.of(tester.element(find.text('Ver la ruta'))).pop();
      await tester.pumpAndSettle();
      // La segunda tanda de Flow: otras dos páginas con sus dibujos.
      await goTo('Puente Romano y Molino de la Albolafia');
      await shot(tester, '10-flow-pagina-2$tag');
      await goTo('Salón Rico');
      await shot(tester, '10-flow-pagina-3$tag');
      // La tercera tanda: la página de «Guardianes del puente», con el
      // gran ángel entero, sin cortar.
      await goTo('Pista 4: el gran ángel');
      await shot(tester, '10-flow-pagina-4$tag');
      await goTo('PEGATINAS');
      await shot(tester, '10-acabados-pegatinas$tag');
      await tester.drag(find.text('PEGATINAS'), const Offset(0, -900));
      await tester.pumpAndSettle();
      await shot(tester, '10-acabados-pegatinas-1$tag');
      await tester.drag(find.text('De temáticas'), const Offset(0, -500));
      await tester.pumpAndSettle();
      await shot(tester, '10-acabados-pegatinas-2$tag');
    }, skip: _dir == null);
  }

  // Las pegatinas: ninguna cuadrada. Arriba, las formas que se ven mientras
  // no hay dibujo; abajo, una troquelada por su silueta con cada acabado.
  // El dibujo es una prueba hecha con código (test/fixtures), no del álbum.
  testWidgets('pegatinas: formas y troquel', (tester) async {
    phone(tester);
    final state = await appState();
    final level = passportLevels[1];
    AlbumSticker sticker(StickerShape shape, Finish finish, {String? art, bool earned = true}) =>
        AlbumSticker(
          id: 'level:${shape.json}-${finish.json}',
          title: shape.json,
          how: '',
          earned: earned,
          level: level,
          art: art,
          finish: finish,
          shape: shape,
        );
    const farol = 'test/fixtures/cordoba--farol.webp';
    Widget cell(AlbumSticker s, String label) => SizedBox(
      width: 104,
      child: Column(
        children: [
          StickerArt(sticker: s, size: 84),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AlbumColors.ink)),
        ],
      ),
    );
    final shapes = StickerShape.values.where((s) => s != StickerShape.dieCut).toList();
    await tester.pumpWidget(
      frame(
        state,
        DefaultAssetBundle(
          bundle: _FixtureBundle(),
          child: Scaffold(
            backgroundColor: AlbumColors.paper,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 14,
                  children: [
                    for (final (i, shape) in shapes.indexed)
                      cell(sticker(shape, Finish.values[i % Finish.values.length]), shape.json),
                    cell(
                      sticker(StickerShape.circle, Finish.shine, earned: false),
                      'sin conseguir',
                    ),
                    for (final f in Finish.values)
                      cell(sticker(StickerShape.dieCut, f, art: farol), 'troquel · ${f.json}'),
                    cell(
                      sticker(StickerShape.dieCut, Finish.shine, art: farol, earned: false),
                      'troquel · sin conseguir',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, '10-pegatinas-formas');
    expect(tester.takeException(), isNull);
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
    await tester.tap(find.text('Mis rutas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Creadas'));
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
    await tester.tap(find.text('Pasaporte'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apariencia'));
    await tester.pumpAndSettle();
    await shot(tester, '24-oscuro-apariencia');
    await tester.tap(find.text('Siempre oscuro'));
    await tester.pumpAndSettle();
    expect(state.themeMode.value, ThemeMode.dark);
    expect(await state.storage.loadThemeMode(), 'dark');
    await tester.tapAt(const Offset(20, 20)); // cierra la hoja
    await tester.pumpAndSettle();
    expect(find.text('apariencia'), findsNothing);
    await tester.pageBack(); // sale de Ajustes
    await tester.pumpAndSettle();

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

  testWidgets('intro', (tester) async {
    // Sin audio en las pruebas: la intro lleva el tiempo ella misma.
    makeIntroPlayer = SilentIntroPlayer.new;
    addTearDown(() => makeIntroPlayer = JustAudioIntroPlayer.new);
    phone(tester);
    final state = await appState();
    final timeline = IntroTimeline.parse(File(IntroTimeline.manifest).readAsStringSync());
    var now = 0.0;
    Future<void> wait(double seconds) async {
      for (var t = 0.0; t < seconds; t += 0.05) {
        await tester.pump(const Duration(milliseconds: 50));
        now += 0.05;
      }
    }

    // En claro y en oscuro, según el modo de la app.
    for (final dark in [false, true]) {
      final mode = dark ? '-oscuro' : '';
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(frame(state, WelcomePage(onDone: () {}), dark: dark));
      now = 0;
      await wait(1.5);
      await shot(tester, '18-intro$mode-0-portada');
      await tester.tap(find.text('Escuchar la intro'));
      await tester.pump();
      now = 0;
      // Como suena con audio: sin subtítulos.
      await tester.tap(find.byTooltip('Quitar los subtítulos'));
      for (final (i, scene) in timeline.scenes.indexed) {
        if (i > 0) {
          await tester.tap(find.text('Siguiente'));
          await tester.pump();
          now = scene.start + 0.02;
        }
        // Los tres cromos ya puestos y el primero aún a lápiz, justo antes de
        // que el narrador diga «en color».
        if (scene.id == 'album') {
          await wait((timeline.cues['color'] ?? scene.start + 4.7) - 0.3 - now);
          await shot(tester, '18-intro$mode-${i + 1}-${scene.id}-lapiz');
        }
        // Cuando el narrador termina: todo lo de la escena ya ha salido.
        final end = math.min(scene.speech.$2 + 0.4, timeline.sceneEnd(i) - 0.4);
        await wait(end - now);
        await shot(tester, '18-intro$mode-${i + 1}-${scene.id}');
        if (scene.id == 'verdad') {
          await tester.tap(find.byTooltip('Poner subtítulos'));
          await tester.pump();
          await shot(tester, '18-intro$mode-${i + 1}-${scene.id}-subtitulos');
          await tester.tap(find.byTooltip('Quitar los subtítulos'));
          await tester.pump();
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
  }, skip: _dir == null);

  testWidgets('antes de empezar: permiso de ubicación', (tester) async {
    for (final (dark, tag) in [(false, ''), (true, '-oscuro')]) {
      for (final (access, name) in [
        (LocationAccess.denied, 'sin-permiso'),
        (LocationAccess.granted, 'con-permiso'),
        (LocationAccess.deniedForever, 'bloqueado'),
      ]) {
        if (dark && access != LocationAccess.denied) continue;
        phone(tester);
        final state = await appState(location: FakeLocation(access: access));
        await tester.pumpWidget(
          frame(state, RouteDetailPage(route: state.playableRoutes.first), dark: dark),
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Empezar').first);
        await tester.pumpAndSettle();
        await shot(tester, '17-antes-de-empezar-$name$tag');
        await tester.pumpWidget(const SizedBox());
      }
    }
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
    // Los sellos caen uno tras otro.
    for (var t = 0; t < 2500; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await shot(tester, '06b-final');
    // Después, el sello de ruta y el nivel nuevo.
    for (var t = 0; t < 3000; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await shot(tester, '06c-final-sello-de-ruta');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  }, skip: _dir == null);

  testWidgets('llegada con confirmación', (tester) async {
    phone(tester);
    final state = await appState();
    const torre = GeoPoint(37.8890, -4.7740);
    final narrator = FakeNarrator(autoComplete: false);
    final location = FakeLocation();
    var now = t0;
    final c = TourController(
      route: route,
      narrator: narrator,
      location: location,
      storage: state.storage,
      feedback: FakeFeedback(),
      places: StopPlaces({'pilot-r1/01-torre-de-la-malmuerta': torre}),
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

/// Los recursos de siempre, más los dibujos de prueba de test/fixtures.
class _FixtureBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('test/fixtures/')) return ByteData.sublistView(File(key).readAsBytesSync());
    return rootBundle.load(key);
  }
}
