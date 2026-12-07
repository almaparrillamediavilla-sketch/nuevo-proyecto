import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/routing/custom_route.dart';
import 'package:ruta_app/core/routing/route_builder.dart';
import 'package:ruta_app/core/routing/route_plan.dart';
import 'package:ruta_app/core/services/storage.dart';
import 'package:ruta_app/core/ui/theme.dart';
import 'package:ruta_app/features/create/create_route_page.dart';
import 'package:ruta_app/features/route_detail/route_detail_page.dart';
import 'package:ruta_app/features/route_overview/route_overview_page.dart';
import 'package:ruta_app/features/route_overview/route_plan_view.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;
import 'route_builder_test.dart' show realCandidates;

final _places = StopPlaces.parse(
  jsonDecode(File('../content/cities/cordoba/places.json').readAsStringSync())
      as Map<String, Object?>,
);

Future<AppState> _state({MemoryStorage? storage}) async {
  final state = AppState(storage: storage ?? MemoryStorage());
  final catalog = loadRealCatalog();
  await state.load(
    catalog: () async => catalog,
    route: (entry) async => loadRealRoute(entry.scripts!),
    places: (_) async => _places,
  );
  return state;
}

Widget _app(AppState state, Widget home, {bool dark = false}) => AppScope(
  state: state,
  child: MaterialApp(
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    home: home,
  ),
);

void main() {
  final builder = RouteBuilder(candidates: realCandidates, places: _places);

  test('el plano de cada ruta tiene todas sus paradas y mide lo mismo que el motor', () {
    for (final c in realCandidates) {
      final plan = RoutePlan.of(c.content, places: _places);
      expect(plan.unlocated, 0, reason: c.key);
      expect(plan.stops, hasLength(c.content.stops.length));
      expect(plan.stops.first.meters, isNull, reason: 'sin salida, la primera no tiene tramo');
      for (final s in plan.stops.skip(1)) {
        expect(s.meters, isNotNull);
        expect(s.walk, walkingTime(s.meters!, Pace.normal));
      }
      // Todas las paradas, también la opcional: como Chapter con opcional.
      expect(
        plan.meters,
        closeTo(builder.inner(Chapter(c, withOptional: true)), 0.001),
        reason: c.key,
      );
    }
  });

  test('una ruta a medida: mismas distancias y tiempo a pie que la propuesta', () {
    final sinagoga = _places.of('ciudad-1236/03-sinagoga')!;
    for (final pace in Pace.values) {
      final p = builder.build(
        RouteRequest(minutes: 120, start: sinagoga, startLabel: 'la Sinagoga', pace: pace),
      );
      expect(p.chapters.length, greaterThan(1));
      final plan = RoutePlan.of(
        composeRoute(p.chapters, key: 'k', title: 't'),
        places: _places,
        pace: pace,
        start: sinagoga,
        startLabel: 'la Sinagoga',
      );
      expect(plan.stops, hasLength(p.stopCount));
      expect(plan.meters, closeTo(p.meters, 0.001));
      expect(plan.startMeters, closeTo(p.startMeters!, 0.001));
      expect(plan.walk, p.walk);
    }
  });

  test('paradas sin punto: no se miden sus tramos y se cuentan aparte', () {
    final route = realCandidates.first.content;
    final ids = [for (final s in route.stops) s.id];
    final some = StopPlaces(
      {
        for (final id in ids)
          if (id != ids[1]) id: _places.of(id)!,
      },
      near: {ids.first},
    );
    final plan = RoutePlan.of(route, places: some);
    expect(plan.unlocated, 1);
    expect(plan.stops[0].source, PointSource.near);
    expect(plan.stops[1].source, PointSource.unknown);
    expect(plan.stops[1].meters, isNull, reason: 'falta el punto de llegada');
    expect(plan.stops[2].meters, isNull, reason: 'falta el punto de salida');
    expect(plan.stops[2].source, PointSource.place);
  });

  test('distancias en texto', () {
    expect(formatMeters(0), '50 m');
    expect(formatMeters(349), '350 m');
    expect(formatMeters(1234), '1,2 km');
  });

  testWidgets('desde la ficha: ver la ruta y empezar', (tester) async {
    tester.view.physicalSize = const Size(390, 4000); // todo a la vista
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await _state();
    final route = state.playableRoutes.first;
    await tester.pumpWidget(_app(state, RouteDetailPage(route: route)));
    await tester.pumpAndSettle();
    expect(find.text('El recorrido'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Ver la ruta'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteOverviewPage), findsOneWidget);
    expect(find.byType(RoutePlanView), findsOneWidget);
    expect(find.text('Paso a paso'), findsOneWidget);
    final stops = route.content.stops;
    for (final s in stops) {
      expect(find.textContaining(s.title), findsWidgets, reason: s.title);
    }
    expect(
      find.byIcon(Icons.directions_walk),
      findsNWidgets(stops.length - 1),
      reason: 'un tramo entre cada dos paradas',
    );

    await tester.tap(find.text('Empezar el recorrido'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteOverviewPage), findsNothing);
    expect(find.text('Antes de empezar'), findsOneWidget, reason: 'sigue el paso de siempre');
  });

  testWidgets('la propuesta de «Tu ruta» se ve con su salida e historias', (tester) async {
    tester.view.physicalSize = const Size(390, 4000); // todo a la vista
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = await _state();
    final request = RouteRequest(
      minutes: 120,
      start: state.places.of('ciudad-1236/03-sinagoga'),
      startLabel: 'la Sinagoga',
    );
    await tester.pumpWidget(_app(state, CreateRoutePage(initial: request)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver la ruta'));
    await tester.pumpAndSettle();
    expect(find.text('Salida: desde la Sinagoga'), findsOneWidget);
    expect(find.textContaining('Historia 1 · '), findsOneWidget);
    expect(find.textContaining('Historia 2 · '), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(RouteOverviewPage), findsNothing);
    expect(find.text('Tu ruta'), findsOneWidget, reason: 'volver no empieza nada');
  });

  testWidgets('una ruta guardada se abre para verla, no empieza sola', (tester) async {
    tester.view.physicalSize = const Size(390, 4000); // todo a la vista
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = MemoryStorage();
    final keys = realCandidates.take(2).map((c) => c.key).toList();
    await storage.saveCustomRoutes([
      SavedRoute(
        id: '1',
        title: 'Mi paseo',
        created: DateTime(2026, 12, 7),
        minutes: 90,
        pace: Pace.calm,
        chapters: [for (final k in keys) (route: k, optional: false)],
      ).toJson(),
    ]);
    final state = await _state(storage: storage);
    await tester.pumpWidget(_app(state, const AppShell()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mis rutas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mi paseo'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteOverviewPage), findsOneWidget);
    expect(find.textContaining('a ritmo tranquilo'), findsOneWidget);
    expect(find.textContaining('Historia 2 · '), findsOneWidget);
  });

  testWidgets('el plano se dibuja en claro y en oscuro', (tester) async {
    final state = await _state();
    final route = state.playableRoutes.first;
    final plan = RoutePlan.of(route.content, places: state.places);
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        _app(
          state,
          RouteOverviewPage(title: route.content.title, plan: plan, listen: Duration.zero),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(RoutePlanView), findsOneWidget);
    }
  });
}
