// Pantallas de la Fase A de UX: barra de pestañas, Explorar, Lugares, Mis
// rutas, Pasaporte y Ajustes, con el catálogo y los guiones reales.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/services/feedback.dart';
import 'package:ruta_app/core/services/location.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/controls.dart';
import 'package:ruta_app/core/ui/route_card.dart';
import 'package:ruta_app/core/ui/street_map.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:ruta_app/features/route_player/tour_controller.dart';
import 'package:ruta_app/features/route_player/tour_page.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import 'catalog_test.dart' show loadRealCatalog;
import 'city_map_test.dart' show placesWithMap;
import 'content_test.dart' show loadRealRoute;
import 'tour_controller_test.dart' show FakeFeedback, FakeLocation, FakeNarrator;

final _places = StopPlaces.parse(
  jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
      as Map<String, Object?>,
);
final _t0 = DateTime(2026, 12, 6, 18, 30);

Future<AppState> _state([MemoryStorage? storage, LocationSource? location]) async {
  final state = AppState(storage: storage ?? MemoryStorage(), location: location ?? FakeLocation());
  final catalog = loadRealCatalog();
  await state.load(
    catalog: () async => catalog,
    route: (entry) async => loadRealRoute(entry.scripts!),
    places: (_) async => _places,
  );
  return state;
}

Widget _app(AppState state, {double textScale = 1}) => MediaQuery(
  data: MediaQueryData(size: const Size(390, 844), textScaler: TextScaler.linear(textScale)),
  child: AppScope(
    state: state,
    child: MaterialApp(theme: buildLightTheme(), home: const AppShell()),
  ),
);

void _phone(WidgetTester tester, {double height = 844}) {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _tabs = ['Explorar', 'Lugares', 'Mis rutas', 'Pasaporte'];

void main() {
  group('barra de pestañas', () {
    testWidgets('las cuatro pestañas enseñan su nombre siempre', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(await _state()));
      await tester.pumpAndSettle();
      for (final tab in _tabs) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        for (final other in _tabs) {
          expect(find.text(other), findsOneWidget, reason: 'en $tab falta $other');
        }
      }
      expect(find.text('Mapa'), findsNothing);
    });

    testWidgets('cada pestaña mide al menos 48 px y se rellena al elegirla', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(await _state()));
      await tester.pumpAndSettle();
      for (final tab in _tabs) {
        final box = tester.getSize(
          find.ancestor(of: find.text(tab), matching: find.byType(InkWell)).first,
        );
        expect(box.height, greaterThanOrEqualTo(48), reason: tab);
        expect(box.width, greaterThanOrEqualTo(48), reason: tab);
      }
      expect(find.byIcon(Icons.explore), findsOneWidget, reason: 'elegida: icono relleno');
      expect(find.byIcon(Icons.place_outlined), findsOneWidget);
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.place), findsWidgets);
      expect(find.byIcon(Icons.explore_outlined), findsOneWidget);
    });

    testWidgets('con el texto muy grande nada se corta ni se desborda', (tester) async {
      _phone(tester);
      final state = await _state();
      await state.storage.addStamp(state.playableRoutes.first.content.stops.first.id, _t0);
      await state.refresh();
      await tester.pumpWidget(_app(state, textScale: 2));
      await tester.pumpAndSettle();
      for (final tab in _tabs) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
        final label = tester.getRect(find.text(tab));
        final item = tester.getRect(
          find.ancestor(of: find.text(tab), matching: find.byType(InkWell)).first,
        );
        expect(item.contains(label.topLeft) && item.contains(label.bottomRight), isTrue);
      }
    });
  });

  group('Explorar', () {
    testWidgets('se busca por lugar, con recuento y forma de quitarlo', (tester) async {
      _phone(tester, height: 9000);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      final all = state.city!.routes.length;
      expect(find.byType(RouteCard), findsNWidgets(all));
      await tester.enterText(find.byType(TextField), 'malmuerta');
      await tester.pumpAndSettle();
      final hits = find.byType(RouteCard).evaluate().length;
      expect(hits, inInclusiveRange(1, all - 1));
      expect(find.textContaining('con «malmuerta»'), findsOneWidget);
      expect(find.text('Crear mi ruta'), findsNothing, reason: 'al buscar, los resultados suben');
      await tester.tap(find.text('Quitar filtros'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsNWidgets(all));
      expect(find.text('Crear mi ruta'), findsOneWidget);
    });

    testWidgets('sin resultados, un aviso amable que lo devuelve todo', (tester) async {
      _phone(tester, height: 9000);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'xyzzy');
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsNothing);
      expect(find.text('Ninguna ruta coincide'), findsOneWidget);
      await tester.tap(find.text('Ver todas las rutas'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsNWidgets(state.city!.routes.length));
      expect(find.text('xyzzy'), findsNothing, reason: 'también borra lo escrito');
    });

    testWidgets('filtrar por temática y por duración total', (tester) async {
      _phone(tester, height: 9000);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      final topic = state.city!.routes.first.topic;
      await tester.tap(find.text(topic.name).first);
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsNWidgets(state.city!.routesOf(topic).length));
      expect(find.text(topic.pitch), findsOneWidget);
      await tester.ensureVisible(find.text('Hasta 20 min'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hasta 20 min'));
      await tester.pumpAndSettle();
      final cards = tester.widgetList<RouteCard>(find.byType(RouteCard)).toList();
      expect(cards.length, lessThan(state.city!.routesOf(topic).length));
      for (final c in cards) {
        expect(c.facts.entry.topic.id, topic.id);
        expect(c.facts.total!.inSeconds / 60, lessThanOrEqualTo(20.5));
      }
      expect(find.text('Quitar filtros'), findsOneWidget);
    });

    testWidgets('ninguna ruta sale dos veces y Crear está arriba', (tester) async {
      _phone(tester, height: 9000);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      for (final r in state.city!.routes) {
        expect(find.text(r.title), findsOneWidget, reason: r.title);
      }
      expect(find.text('DISPONIBLE'), findsNothing);
      // Solo funcionará sin conexión con el paquete de la ciudad descargado,
      // cuando la app esté publicada: de momento no se promete.
      expect(find.textContaining('SIN CONEXIÓN'), findsNothing);
      final create = tester.getTopLeft(find.text('Dime cuánto tiempo tienes'));
      final firstCard = tester.getTopLeft(find.byType(RouteCard).first);
      expect(create.dy, lessThan(firstCard.dy));
      expect(create.dy, lessThan(844), reason: 'se ve sin desplazarse');
    });

    testWidgets('las tarjetas comparan duración, paradas e inicio', (tester) async {
      _phone(tester, height: 1600);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      final card = find.byType(RouteCard).first;
      expect(find.descendant(of: card, matching: find.textContaining('UNOS ')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.textContaining('PARADAS')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.textContaining('SALE DE ')), findsOneWidget);
    });

    testWidgets('las ciudades que vendrán están aparte, bajo Próximamente', (tester) async {
      _phone(tester);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      expect(find.textContaining('Toledo'), findsNothing, reason: 'no en la lista de rutas');
      await tester.tap(find.byType(CityPill));
      await tester.pumpAndSettle();
      expect(find.text('PRÓXIMAMENTE'), findsOneWidget);
      final soon = tester.getTopLeft(find.text('PRÓXIMAMENTE')).dy;
      for (final c in state.catalog.upcoming) {
        expect(tester.getTopLeft(find.textContaining(c.name)).dy, greaterThan(soon));
      }
    });
  });

  group('guardar rutas', () {
    testWidgets('guardar desde la tarjeta la lleva a Mis rutas → Guardadas', (tester) async {
      _phone(tester, height: 1600);
      final storage = MemoryStorage();
      final state = await _state(storage);
      final entry = state.city!.routes.first;
      await tester.pumpWidget(_app(state));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Guardar ruta: ${entry.title}'));
      await tester.pumpAndSettle();
      expect(state.bookmarks, [entry.id]);
      expect(storage.bookmarks, [entry.id], reason: 'queda en el móvil');
      expect(find.byTooltip('Quitar de guardadas: ${entry.title}'), findsOneWidget);

      await tester.tap(find.text('Mis rutas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardadas'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsOneWidget);
      expect(find.text(entry.title), findsWidgets);

      // Al volver a abrir la app sigue guardada.
      final again = await _state(storage);
      expect(again.isBookmarked(entry), isTrue);
    });

    testWidgets('quitarla la saca de Guardadas', (tester) async {
      _phone(tester, height: 1600);
      final storage = MemoryStorage();
      final state = await _state(storage);
      final entry = state.city!.routes[2];
      await state.toggleBookmark(entry);
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Mis rutas'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsOneWidget, reason: 'abre en Guardadas, lo único');
      await tester.tap(find.byTooltip('Quitar de guardadas: ${entry.title}'));
      await tester.pumpAndSettle();
      expect(storage.bookmarks, isEmpty);
      expect(find.text('Todavía no has guardado ninguna ruta'), findsOneWidget);
    });
  });

  group('Mis rutas', () {
    testWidgets('sin nada, ni catálogo ni ajustes: un aviso con una acción', (tester) async {
      _phone(tester);
      await tester.pumpWidget(_app(await _state()));
      await tester.tap(find.text('Mis rutas'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsNothing);
      for (final s in ['En curso', 'Guardadas', 'Creadas', 'Terminadas']) {
        expect(find.text(s), findsOneWidget);
      }
      for (final setting in ['Apariencia', 'Créditos de las fotos']) {
        expect(find.text(setting), findsNothing);
      }
      expect(find.text('Todavía no has empezado ninguna ruta'), findsOneWidget);
      await tester.tap(find.text('Explorar rutas'));
      await tester.pumpAndSettle();
      expect(find.text('Crear mi ruta'), findsOneWidget, reason: 'vuelve a Explorar');
    });

    testWidgets('en curso con Continuar y terminadas con Repetir', (tester) async {
      _phone(tester, height: 1600);
      final state = await _state();
      final half = state.playableRoutes[0];
      final done = state.playableRoutes[1];
      await state.storage.addStamp(half.content.mainStops.first.id, _t0);
      for (final s in done.content.mainStops) {
        await state.storage.addStamp(s.id, _t0);
      }
      await state.refresh();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Mis rutas'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsOneWidget);
      expect(find.text(half.entry.title), findsWidgets);
      expect(find.widgetWithText(FilledButton, 'Continuar'), findsOneWidget);
      expect(find.textContaining('sigue en ${half.content.mainStops[1].title}'), findsWidgets);
      expect(find.textContaining('CÓRDOBA'), findsWidgets, reason: 'la ciudad en la tarjeta');

      await tester.tap(find.text('Terminadas'));
      await tester.pumpAndSettle();
      expect(find.byType(RouteCard), findsOneWidget);
      expect(find.text(done.entry.title), findsWidgets);
      expect(find.widgetWithText(OutlinedButton, 'Repetir'), findsOneWidget);
      expect(find.text('TERMINADA'), findsOneWidget);
    });
  });

  group('Antes de empezar: permiso de ubicación', () {
    Future<void> openSheet(WidgetTester tester, FakeLocation location) async {
      _phone(tester, height: 1600);
      final storage = MemoryStorage();
      final state = await _state(storage, location);
      final done = state.playableRoutes.first;
      for (final s in done.content.mainStops) {
        await storage.addStamp(s.id, _t0);
      }
      await state.refresh();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Mis rutas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terminadas'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Repetir'));
      await tester.pumpAndSettle();
      expect(find.text('Antes de empezar'), findsOneWidget);
    }

    testWidgets('sin permiso, lo explica y ofrece pedirlo o seguir sin él', (tester) async {
      final location = FakeLocation(access: LocationAccess.denied);
      await openSheet(tester, location);
      expect(find.textContaining('cada parada empieza sola al llegar'), findsOneWidget);
      expect(find.text('Permitir ubicación y empezar'), findsOneWidget);
      expect(find.text('Empezar sin ubicación'), findsOneWidget);
      expect(location.asked, 0, reason: 'la ventana del sistema sale al pulsar, no antes');
    });

    testWidgets('con permiso, solo «Empezar»', (tester) async {
      await openSheet(tester, FakeLocation());
      expect(find.text('Permiso dado'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Empezar'), findsOneWidget);
      expect(find.text('Permitir ubicación y empezar'), findsNothing);
    });

    testWidgets('bloqueado o con la ubicación apagada, lleva a los ajustes', (tester) async {
      final location = FakeLocation(access: LocationAccess.deniedForever);
      await openSheet(tester, location);
      await tester.tap(find.text('Abrir ajustes'));
      await tester.pump();
      expect(location.opened, [LocationAccess.deniedForever]);

      // Al volver de los ajustes con el permiso dado, se actualiza.
      location.access = LocationAccess.granted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Permiso dado'), findsOneWidget);
    });
  });

  group('Pasaporte', () {
    testWidgets('es una colección: nivel y estantería de álbumes, con lo nuevo marcado', (
      tester,
    ) async {
      _phone(tester, height: 9000);
      final semantics = tester.ensureSemantics();
      final state = await _state();
      final first = state.playableRoutes.first;
      await state.storage.addStamp(first.content.mainStops.first.id, _t0);
      await state.refresh();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      // El primer cromo ya sube de nivel.
      // El nivel es de la ciudad y se mide con la parte de sus paradas.
      final cordoba = state.collection().cityOf('cordoba')!;
      final toCaminante = cordoba.steps[2] - 1;
      expect(find.text('PASEANTE'), findsOneWidget);
      expect(find.text('CÓRDOBA · NIVEL 2 DE 6'), findsOneWidget);
      expect(find.text('Te faltan $toCaminante paradas para Caminante.'), findsOneWidget);
      // La estantería: el álbum de la ciudad, sin las páginas desplegadas.
      final album = state.albumOf(cordoba);
      expect(find.text('MIS ÁLBUMES'), findsOneWidget);
      expect(find.text('PÁGINAS DEL ÁLBUM'), findsNothing);
      expect(find.text('Abrir el álbum'), findsOneWidget);
      expect(find.text('1 de ${album.total} cromos'), findsWidgets);
      expect(find.text('0 en color · 1 a lápiz'), findsOneWidget);
      // La pegatina de Paseante llega con el primer cromo.
      expect(
        find.text(
          '0 de ${state.playableRoutes.length} rutas · '
          '1 de ${album.stickers.length} pegatinas',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Cuando lleguen rutas de otras ciudades'), findsOneWidget);
      // Lo nuevo, marcado en el álbum y en la pestaña.
      expect(find.text('2 NUEVOS'), findsOneWidget);
      expect(find.text('1 cromo nuevo y 1 pegatina nueva'), findsOneWidget);
      expect(find.bySemanticsLabel('Pasaporte, con novedades'), findsOneWidget);
      // Lo más cercano a completarse.
      expect(find.text('CASI LO TIENES'), findsOneWidget);
      final missing = first.content.mainStops.length - 1;
      expect(
        find.text(
          '${missing == 1 ? 'Te falta 1 parada' : 'Te faltan $missing paradas'} '
          'para el sello de «${first.entry.title}»',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Sin sobres ni repetidos'), findsOneWidget);

      // En la portada, las novedades llevan a su página.
      await tester.tap(find.text('Abrir el álbum'));
      await tester.pumpAndSettle();
      expect(find.text('NOVEDADES'), findsOneWidget);
      await tester.tap(find.text('${first.entry.title} · 1'));
      await tester.pumpAndSettle();
      expect(find.text('NUEVO'), findsWidgets);
      // Visto y cerrado, deja de ser nuevo; la pegatina sigue siéndolo
      // hasta ver su página.
      await tester.tap(find.byTooltip('Cerrar el álbum'));
      await tester.pumpAndSettle();
      expect(state.seen[first.content.mainStops.first.id], 'sketch');
      expect(find.text('1 NUEVO'), findsOneWidget);
      expect(find.text('1 pegatina nueva'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('una ruta completa estampa su sello en su página y da su pegatina', (tester) async {
      _phone(tester, height: 9000);
      final state = await _state();
      final route = state.playableRoutes.first;
      final stops = route.content.mainStops;
      for (final stop in stops) {
        await state.storage.addStamp(stop.id, _t0);
      }
      // La primera, escuchada allí.
      await state.storage.addCromo(stops.first.id, _t0);
      await state.refresh();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      final cordoba = state.collection().cityOf('cordoba')!;
      final album = state.albumOf(cordoba);
      expect(
        find.text(
          '1 de ${state.playableRoutes.length} rutas · '
          '${album.earnedStickers} de ${album.stickers.length} pegatinas',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Abrir el álbum'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${route.entry.title} · ${stops.length}'));
      await tester.pumpAndSettle();
      expect(find.text('ÁLBUM DE CÓRDOBA'), findsWidgets);
      expect(find.text('Estampado el 6 de diciembre de 2026.'), findsOneWidget);
      final slots = route.content.stops.length;
      expect(
        find.text(
          '$slots cromos · 1 en color · ${stops.length - 1} a lápiz · ${stops.length} nuevos',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(stops.first.title));
      await tester.pumpAndSettle();
      expect(find.text('En color: lo escuchaste allí el 6 de diciembre de 2026.'), findsOneWidget);
      Navigator.of(tester.element(find.text('Ver la ruta'))).pop();
      await tester.pumpAndSettle();
      // Al final del álbum, las pegatinas: la de su temática, conseguida.
      for (var i = 0; i < 30 && find.text('PEGATINAS').evaluate().isEmpty; i++) {
        await tester.tap(find.byTooltip('Página siguiente'));
        await tester.pumpAndSettle();
      }
      expect(find.text('PEGATINAS'), findsOneWidget);
      expect(find.text('De sitios con varias historias'), findsOneWidget);
      expect(find.text('De temáticas'), findsOneWidget);
      expect(find.text('De nivel'), findsOneWidget);
      await tester.tap(find.text(route.entry.topic.name).last);
      await tester.pumpAndSettle();
      expect(find.text('PEGATINA DE TEMÁTICA'), findsOneWidget);
      expect(
        find.text('Ya la tienes. Completa una ruta de ${route.entry.topic.name}.'),
        findsOneWidget,
      );
      Navigator.of(tester.element(find.text('PEGATINA DE TEMÁTICA'))).pop();
      await tester.pumpAndSettle();
      // La de un sitio con varias historias enseña sus cromos.
      await tester.tap(find.text(album.places.first.name));
      await tester.pumpAndSettle();
      expect(find.text('PEGATINA DE SITIO'), findsOneWidget);
      expect(find.text('SUS CROMOS, UNO POR HISTORIA'), findsOneWidget);
    });

    testWidgets('el nivel explica cómo se sube, con lo que pide hoy en la ciudad', (tester) async {
      _phone(tester, height: 1600);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      expect(find.text('OYENTE'), findsOneWidget);
      await tester.tap(find.text('OYENTE'));
      await tester.pumpAndSettle();
      expect(find.text('Cómo se sube de nivel'), findsOneWidget);
      for (final level in [
        'Paseante · la primera parada',
        'Caminante · el 10 % de las paradas',
        'Leyenda · todas las rutas',
      ]) {
        expect(find.text(level), findsOneWidget, reason: level);
      }
      // Lo que pide cada nivel sale de las paradas que tiene hoy la ciudad.
      final steps = state.collection().cityOf('cordoba')!.steps;
      expect(find.textContaining('Hoy, ${steps[4]} paradas en Córdoba.'), findsOneWidget);
      expect(find.textContaining('Lo conseguido no se pierde nunca.'), findsOneWidget);
    });

    testWidgets('un cromo escuchado desde otro sitio está a lápiz y dice cómo colorearlo', (
      tester,
    ) async {
      _phone(tester, height: 9000);
      final state = await _state();
      final first = state.playableRoutes.first;
      final stop = first.content.stops.first;
      await state.storage.addStamp(stop.id, _t0);
      await state.refresh();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir el álbum'));
      await tester.pumpAndSettle();
      expect(find.text('Colecciona la ciudad, vive la ruta'), findsOneWidget, reason: 'portada');
      await tester.tap(find.text('${first.entry.title} · 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(stop.title));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'A lápiz: lo escuchaste el 6 de diciembre de 2026, pero no desde la parada. '
          'Escúchalo allí y se pondrá en color.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Aún sin ilustración: de momento lleva el dibujo de su sello.'),
        findsOneWidget,
      );
      expect(find.text('Ver la ruta'), findsOneWidget);
    });

    testWidgets('un sitio de varias rutas enseña sus otras historias y lleva a ellas', (
      tester,
    ) async {
      _phone(tester, height: 9000);
      final state = await _state();
      final cordoba = state.collection().cityOf('cordoba')!;
      final torre = state
          .albumOf(cordoba)
          .places
          .singleWhere((p) => p.name == 'Torre de la Malmuerta');
      final mine = torre.slots.first;
      final other = torre.slots.firstWhere((s) => s.seal.entry.id != mine.seal.entry.id);
      await state.storage.addStamp(mine.stop.id, _t0);
      await state.refresh();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir el álbum'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${mine.seal.entry.title} · 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(mine.stop.title).first);
      await tester.pumpAndSettle();
      expect(find.text('OTRAS HISTORIAS DE ESTE SITIO'), findsOneWidget);
      expect(find.textContaining('Torre de la Malmuerta sale en 3 rutas'), findsOneWidget);
      // Cada otra historia, con su ruta; al tocarla, se abre en su página.
      await tester.tap(find.text(other.seal.entry.title.toUpperCase()).first);
      await tester.pumpAndSettle();
      expect(
        find.text('CROMO ${other.number} · ${other.seal.entry.title.toUpperCase()}'),
        findsOneWidget,
      );
    });

    testWidgets('la rueda abre los ajustes que salieron de Mis rutas', (tester) async {
      _phone(tester, height: 1200);
      await tester.pumpWidget(_app(await _state()));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      for (final setting in [
        'Apariencia',
        'Ver la intro',
        'Créditos de las fotos',
        'Acerca de esta versión',
      ]) {
        expect(find.text(setting), findsOneWidget);
      }
      expect(find.text('Borrar puntos marcados'), findsNothing, reason: 'ya no se guardan');
      expect(find.text('Versión de prueba $appVersion'), findsOneWidget);
    });

    testWidgets('la rueda de Ajustes está arriba en todas las pestañas', (tester) async {
      _phone(tester, height: 1200);
      await tester.pumpWidget(_app(await _state()));
      await tester.pumpAndSettle();
      for (final tab in ['Explorar', 'Lugares', 'Mis rutas', 'Pasaporte']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        final gear = find.byTooltip('Ajustes');
        expect(gear, findsOneWidget, reason: tab);
        expect(tester.getTopLeft(gear).dy, lessThan(120), reason: '$tab: arriba');
        await tester.tap(gear);
        await tester.pumpAndSettle();
        expect(find.text('Ver la intro'), findsOneWidget, reason: tab);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('«Empezar cada parada al llegar» viene encendido y se guarda', (tester) async {
      _phone(tester);
      final storage = MemoryStorage();
      final state = await _state(storage);
      await state.refresh();
      expect(state.autoStart, isTrue, reason: 'por defecto');
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Pasaporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(find.text('Empezar cada parada al llegar'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(storage.autoStart, isFalse);
      expect(find.textContaining('te pregunta si empiezas'), findsOneWidget);
    });
  });

  group('Fin de ruta', () {
    testWidgets('se estampan el sello de ruta y el nivel nuevo', (tester) async {
      _phone(tester, height: 3000);
      final state = await _state();
      final route = state.playableRoutes.first;
      final c = TourController(
        route: route.content,
        narrator: FakeNarrator(autoComplete: false),
        location: FakeLocation(),
        storage: state.storage,
        feedback: FakeFeedback(),
        paragraphGap: Duration.zero,
        segmentGap: Duration.zero,
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildLightTheme(),
            home: TourPage(route: route, controller: c),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      // Todas las paradas, sin las opcionales.
      for (var i = 0; i < 500 && c.phase != TourPhase.finished; i++) {
        switch (c.phase) {
          case TourPhase.walking || TourPhase.arrived:
            await tester.runAsync(c.iAmHere);
          case TourPhase.askOptional:
            c.chooseOptional(false);
          default:
            c.nextPart();
        }
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      }
      expect(c.phase, TourPhase.finished);
      for (var t = 0; t < 8000; t += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('¡Sello de ruta!'), findsOneWidget);
      expect(find.text('«${route.entry.title}», completa.'), findsOneWidget);
      final after = state.collection({
        for (final st in route.content.mainStops) st.id: DateTime(2026),
      });
      final level = after.cityOf('cordoba')!.level;
      expect(level.rank, greaterThan(0));
      expect(find.text('Nuevo nivel: ${level.name}'), findsOneWidget);
      expect(find.textContaining('En Córdoba.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Lugares', () {
    testWidgets('un rincón, muchas historias: cada lugar con las rutas que pasan', (tester) async {
      _phone(tester, height: 2400);
      final opened = <Uri>[];
      final original = openExternal;
      openExternal = (uri) async {
        opened.add(uri);
        return true;
      };
      addTearDown(() => openExternal = original);
      final state = await _state();
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      expect(find.text('lugares'), findsOneWidget);
      expect(find.textContaining('Un rincón, muchas historias'), findsOneWidget);
      expect(find.textContaining('en preparación'), findsNothing);
      expect(find.textContaining('sin conexión'), findsNothing);
      expect(find.textContaining('marcado'), findsNothing);
      // Arriba, los lugares por los que pasan más rutas, sin «(Córdoba)».
      expect(find.text('Torre de la Malmuerta'), findsOneWidget);
      expect(find.text('3 rutas · 5 paradas'), findsWidgets);
      await tester.tap(find.text('Torre de la Malmuerta'));
      await tester.pumpAndSettle();
      expect(find.text('Aquí o muy cerca pasan 3 rutas'), findsOneWidget);
      expect(find.text('Parada 1: Torre de la Malmuerta'), findsWidgets);
      await tester.tap(find.text('Abrir en la app de mapas'));
      await tester.pumpAndSettle();
      final torre = _places.of('pilot-r1/01-torre-de-la-malmuerta')!;
      expect(opened.single.scheme, 'geo');
      expect(opened.single.toString(), contains('${torre.latitude}'));
      // Cada ruta abre su ficha.
      await tester.tap(find.text('Crónica negra').last);
      await tester.pumpAndSettle();
      expect(find.text('Ver la ruta'), findsWidgets);
    });

    testWidgets('se busca por el lugar, por una parada o por una ruta', (tester) async {
      _phone(tester, height: 2400);
      await tester.pumpWidget(_app(await _state()));
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'corredera');
      await tester.pumpAndSettle();
      expect(find.text('Plaza de la Corredera'), findsOneWidget);
      expect(find.text('Torre de la Malmuerta'), findsNothing);
      await tester.enterText(find.byType(TextField), 'cronica negra');
      await tester.pumpAndSettle();
      expect(find.text('Torre de la Malmuerta'), findsOneWidget, reason: 'por la ruta');
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Ningún lugar coincide'), findsOneWidget);
      await tester.tap(find.text('Ver todos los lugares'));
      await tester.pumpAndSettle();
      expect(find.text('Torre de la Malmuerta'), findsOneWidget);
    });

    testWidgets('«Cerca de ti» ordena por distancia y no guarda la posición', (tester) async {
      _phone(tester, height: 9000);
      final torre = _places.of('pilot-r1/01-torre-de-la-malmuerta')!;
      final location = FakeLocation()..position = torre.offset(100, 90);
      final storage = MemoryStorage();
      await tester.pumpWidget(_app(await _state(storage, location)));
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      // Con el mismo número de rutas, por orden alfabético.
      expect(top('Plaza de la Corredera'), lessThan(top('Torre de la Malmuerta')));
      await tester.tap(find.text('Cerca de ti'));
      await tester.pumpAndSettle();
      expect(top('Torre de la Malmuerta'), lessThan(top('Plaza de la Corredera')));
      expect(find.textContaining('a 100 m'), findsWidgets);
      expect(storage.points, isEmpty);
      await tester.tap(find.text('Con más historias'));
      await tester.pumpAndSettle();
      expect(find.textContaining('a 100 m'), findsNothing);
    });

    testWidgets('«Cerca de ti» lejos de la ciudad o sin permiso lo explica', (tester) async {
      _phone(tester, height: 2400);
      final far = FakeLocation()..position = const GeoPoint(37.1773, -3.5986); // Granada
      await tester.pumpWidget(_app(await _state(null, far)));
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerca de ti'));
      await tester.pumpAndSettle();
      expect(
        find.text('Estás lejos de Córdoba. Cuando estés allí, verás qué tienes más cerca.'),
        findsOneWidget,
      );

      final blocked = FakeLocation(access: LocationAccess.deniedForever);
      await tester.pumpWidget(_app(await _state(null, blocked)));
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerca de ti'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sin la ubicación'), findsOneWidget);
      await tester.tap(find.text('Abrir ajustes'));
      expect(blocked.opened, [LocationAccess.deniedForever]);
    });

    testWidgets('con mapa de calles, cada punto abre su lugar', (tester) async {
      _phone(tester, height: 2400);
      final state = AppState(storage: MemoryStorage(), location: FakeLocation());
      await state.load(
        catalog: () async => loadRealCatalog(),
        route: (entry) async => loadRealRoute(entry.scripts!),
        places: (_) async => placesWithMap,
      );
      await tester.pumpWidget(_app(state));
      await tester.tap(find.text('Lugares'));
      await tester.pumpAndSettle();
      final map = tester.widget<StreetMapView>(find.byType(StreetMapView));
      expect(map.drawing.isPlaces, isTrue);
      expect(map.drawing.markers, hasLength(greaterThan(30)));
      map.onMarkerTap!(0);
      await tester.pumpAndSettle();
      expect(find.text('Abrir en la app de mapas'), findsOneWidget);
      Navigator.of(tester.element(find.text('Abrir en la app de mapas'))).pop();
      await tester.pumpAndSettle();

      // Al buscar, el mapa enseña solo los lugares que coinciden.
      await tester.enterText(find.byType(TextField), 'corredera');
      await tester.pumpAndSettle();
      final found = tester.widget<StreetMapView>(find.byType(StreetMapView));
      expect(found.drawing.markers, hasLength(1));
      found.onMarkerTap!(0);
      await tester.pumpAndSettle();
      expect(find.text('Plaza de la Corredera'), findsWidgets);
      expect(find.text('Abrir en la app de mapas'), findsOneWidget);
    });
  });
}
