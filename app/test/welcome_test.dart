// La intro de la primera vez y el movimiento: sale una vez, va al ritmo de su
// grabación, se puede ver sin sonido, saltar o volver a ver desde Ajustes, y
// respeta «quitar animaciones».
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/app.dart';
import 'package:ruta_app/core/app_state.dart';
import 'package:ruta_app/core/content/intro.dart';
import 'package:ruta_app/core/content/places.dart';
import 'package:ruta_app/core/services/intro_player.dart';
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

Widget _app(AppState state, {bool reduceMotion = false, ThemeMode mode = ThemeMode.light}) =>
    MediaQuery(
      data: MediaQueryData(size: const Size(390, 900), disableAnimations: reduceMotion),
      child: AppScope(
        state: state,
        child: MaterialApp(
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: mode,
          home: const AppShell(),
        ),
      ),
    );

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

// La fuente, en content/; la app lee su copia en assets/.
final _timeline = IntroTimeline.parse(
  File('../content/intro/audio/manifest.json').readAsStringSync(),
);

/// Lo que se ve en grande en cada escena de la grabación.
const _headlines = {
  'escucha': 'ESCUCHA',
  'camina': 'GUARDA EL MÓVIL Y CAMINA',
  'historias': 'HISTORIAS, NO FECHAS',
  'rincon': 'UN RINCÓN, MUCHAS HISTORIAS',
  'verdad': 'SABES QUÉ ES VERDAD',
  'ritmo': 'A TU RITMO',
  'album': '¿EMPEZAMOS?',
};

/// Reproductor de mentira: dice que suena y está donde la prueba lo pone.
class _FakePlayer implements IntroPlayer {
  final calls = <String>[];
  Duration now = Duration.zero;
  bool muted = false;

  @override
  Future<bool> load(String asset) async {
    calls.add('load $asset');
    return true;
  }

  @override
  void play() => calls.add('play');

  @override
  void pause() => calls.add('pause');

  @override
  void seek(Duration to) {
    calls.add('seek');
    now = to;
  }

  @override
  void setMuted(bool muted) => this.muted = muted;

  @override
  Duration? get position => now;

  @override
  Future<void> dispose() async => calls.add('dispose');
}

/// Abre la app por primera vez y empieza la intro.
Future<(MemoryStorage, AppState)> _startIntro(
  WidgetTester tester, {
  bool sound = true,
  bool reduceMotion = false,
  ThemeMode mode = ThemeMode.light,
}) async {
  _phone(tester);
  final storage = MemoryStorage()..welcomeSeen = false;
  final state = await _state(storage);
  await tester.pumpWidget(_app(state, reduceMotion: reduceMotion, mode: mode));
  await tester.pumpAndSettle();
  await tester.tap(find.text(sound ? 'Escuchar la intro' : 'Verla sin sonido'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return (storage, state);
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.text('Siguiente'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Duration _seconds(double s) => Duration(milliseconds: (s * 1000).round());

void main() {
  setUp(() => makeIntroPlayer = SilentIntroPlayer.new);
  tearDown(() => makeIntroPlayer = JustAudioIntroPlayer.new);

  test('la grabación de la intro: escenas, subtítulos y momentos cuadran', () {
    expect(File('../content/intro/audio/intro.mp3').existsSync(), isTrue);
    expect(_timeline.audio, 'assets/content/audio/intro.mp3');
    expect(_timeline.scenes.map((s) => s.id), _headlines.keys);
    for (final (i, s) in _timeline.scenes.indexed) {
      expect(s.text, isNotEmpty, reason: s.id);
      expect(s.speech.$1, greaterThan(s.start), reason: '${s.id}: cambia antes de que hable');
      expect(s.speech.$2, lessThan(_timeline.sceneEnd(i)), reason: '${s.id}: acaba en su escena');
    }
    expect(_timeline.duration, greaterThan(_timeline.scenes.last.speech.$2));
    for (final MapEntry(:key, :value) in _timeline.cues.entries) {
      final s = _timeline.scenes[_timeline.sceneAt(value)];
      expect(value, inInclusiveRange(s.speech.$1, s.speech.$2), reason: key);
    }
  });

  group('intro de la primera vez', () {
    testWidgets('sale la primera vez, va escena a escena y no vuelve a salir', (tester) async {
      final (storage, _) = await _startIntro(tester, sound: false);
      expect(find.text('Crear mi ruta'), findsNothing, reason: 'todavía no se ve la app');
      expect(find.text('ESCUCHA'), findsOneWidget);
      // Sin sonido, con subtítulos: lo que dice el narrador.
      expect(find.text(_timeline.scenes.first.text), findsOneWidget);

      // Sola, al ritmo de la grabación…
      await tester.pump(_seconds(_timeline.scenes[1].start));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('GUARDA EL MÓVIL Y CAMINA'), findsOneWidget);
      expect(find.text(_timeline.scenes[1].text), findsOneWidget);

      // …o tocando «Siguiente».
      for (final s in _timeline.scenes.skip(2)) {
        await _next(tester);
        expect(find.text(_headlines[s.id]!), findsOneWidget, reason: s.id);
        expect(find.text(s.text), findsOneWidget, reason: s.id);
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

    testWidgets('se puede saltar desde la portada', (tester) async {
      _phone(tester);
      final storage = MemoryStorage()..welcomeSeen = false;
      await tester.pumpWidget(_app(await _state(storage)));
      await tester.pumpAndSettle();
      expect(find.text('ANDA, MIRA, ESCUCHA'), findsOneWidget);
      expect(find.text('Ponte los auriculares'), findsOneWidget);
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      expect(find.text('Crear mi ruta'), findsOneWidget);
      expect(storage.welcomeSeen, isTrue);
    });

    testWidgets('con sonido, las escenas siguen al audio y «Siguiente» lo lleva', (tester) async {
      final player = _FakePlayer();
      makeIntroPlayer = () => player;
      await _startIntro(tester);
      expect(player.calls, ['load ${_timeline.audio}', 'play']);
      expect(player.muted, isFalse);
      expect(
        find.text(_timeline.scenes.first.text),
        findsNothing,
        reason: 'con sonido, sin subtítulos',
      );

      // El audio va por la tercera escena: la pantalla también.
      player.now = _seconds(_timeline.scenes[2].start + 0.3);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('HISTORIAS, NO FECHAS'), findsOneWidget);

      await _next(tester);
      expect(player.calls.last, 'seek');
      expect(player.now.inMilliseconds / 1000, closeTo(_timeline.scenes[3].start, 0.05));
      expect(find.text('UN RINCÓN, MUCHAS HISTORIAS'), findsOneWidget);

      // Silenciar pone los subtítulos; se pueden quitar.
      await tester.tap(find.byTooltip('Silenciar'));
      await tester.pump();
      expect(player.muted, isTrue);
      expect(find.text(_timeline.scenes[3].text), findsOneWidget);
      await tester.tap(find.byTooltip('Quitar los subtítulos'));
      await tester.pump();
      expect(find.text(_timeline.scenes[3].text), findsNothing);

      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      expect(player.calls, containsAllInOrder(['pause', 'dispose']));
      expect(find.text('Crear mi ruta'), findsOneWidget);
    });

    testWidgets('sin audio no ofrece silenciar', (tester) async {
      await _startIntro(tester);
      expect(find.byTooltip('Silenciar'), findsNothing);
      expect(find.byTooltip('Quitar los subtítulos'), findsOneWidget);
    });

    testWidgets('se para al salir de la app y sigue al volver', (tester) async {
      final player = _FakePlayer();
      makeIntroPlayer = () => player;
      await _startIntro(tester);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      expect(player.calls.last, 'pause');
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      expect(player.calls.last, 'play');
    });

    testWidgets('nombra temáticas del catálogo y no se ata a ninguna ciudad', (tester) async {
      final (_, state) = await _startIntro(tester, sound: false);
      while (find.text('UN RINCÓN, MUCHAS HISTORIAS').evaluate().isEmpty) {
        await _next(tester);
      }
      await tester.pump(const Duration(seconds: 7));
      for (final id in ['misterio', 'amor-y-palabra', 'oficios-y-sabores', 'en-familia']) {
        final topic = state.catalog.topics.firstWhere((t) => t.id == id);
        expect(find.text(topic.name.toUpperCase()), findsOneWidget, reason: id);
      }
      while (find.text('Empezar a explorar').evaluate().isEmpty) {
        await _next(tester);
      }
      // La app irá sumando ciudades: el final no nombra la de ahora.
      expect(find.text('Cada parada, un cromo para tu álbum'), findsOneWidget);
      expect(find.textContaining(state.city!.name), findsNothing);
    });

    testWidgets('sigue el modo claro u oscuro de la app', (tester) async {
      Color background() {
        final scaffold = find.descendant(
          of: find.byType(WelcomePage),
          matching: find.byType(Scaffold),
        );
        return Theme.of(tester.element(scaffold)).scaffoldBackgroundColor;
      }

      await _startIntro(tester, sound: false);
      expect(background(), AppColors.rosa);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await _startIntro(tester, sound: false, mode: ThemeMode.dark);
      expect(background(), AppColors.noche);
      // Todas las escenas se pintan en los dos modos.
      while (find.text('Empezar a explorar').evaluate().isEmpty) {
        await _next(tester);
        await tester.pump(const Duration(seconds: 3));
      }
      expect(tester.takeException(), isNull);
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
      await tester.tap(find.text('Ver la intro'));
      await tester.pumpAndSettle();
      expect(find.text('ANDA, MIRA, ESCUCHA'), findsOneWidget);
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      expect(find.text('Ver la intro'), findsOneWidget);
    });

    testWidgets('con «quitar animaciones», cada cosa aparece en su momento sin moverse', (
      tester,
    ) async {
      await _startIntro(tester, sound: false, reduceMotion: true);
      while (find.text('SABES QUÉ ES VERDAD').evaluate().isEmpty) {
        await _next(tester);
      }
      // Justo después de «lo documentado»: un sello puesto y dos por poner,
      // ninguno a medias.
      final verdad = _timeline.scenes.firstWhere((s) => s.id == 'verdad');
      await tester.pump(_seconds(_timeline.cues['documentado']! - verdad.start));
      final frames = tester.widgetList<StampFrame>(find.byType(StampFrame)).toList();
      expect(frames.map((f) => f.progress), everyElement(anyOf(0.0, 1.0)));
      expect(frames.where((f) => f.progress == 1), hasLength(1));
      expect(frames.where((f) => f.progress == 0), hasLength(2));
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

    testWidgets('un sello al ritmo de otro reloj: a medias gira; al final, tal cual', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const StampFrame(progress: 0.5, child: SizedBox.square(dimension: 80))),
      );
      expect(find.byType(Transform), findsWidgets);
      await tester.pumpWidget(
        host(const StampFrame(progress: 1, child: SizedBox.square(dimension: 80))),
      );
      expect(
        find.descendant(of: find.byType(StampFrame), matching: find.byType(Opacity)),
        findsNothing,
      );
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
