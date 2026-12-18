import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart' show appName;
import '../../core/album.dart';
import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/content/intro.dart';
import '../../core/content/models.dart';
import '../../core/services/intro_player.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/cromo.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/theme.dart';

/// La intro de la primera vez: un minuto narrado, como las rutas, con voz,
/// ambiente de calle, música y efectos. Cuenta para qué sirve la app y en qué
/// se distingue (historias y no fechas, qué es verdad, a tu ritmo) con muy
/// poca letra: cada escena, unas palabras grandes y una animación que va al
/// ritmo de lo que dice el narrador.
///
/// Empieza en una portada que pide ponerse los auriculares; el audio no
/// suena hasta que se pulsa. Se puede ver sin sonido (con subtítulos),
/// pasar de escena tocando la pantalla, saltar y volver a ver desde Ajustes.
/// Con «quitar animaciones», cada cosa aparece en su momento, sin moverse.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onDone});

  /// Al saltarla o terminarla.
  final VoidCallback onDone;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

/// Lo que se ve en cada escena de la grabación: unas palabras grandes, una
/// línea corta y la animación.
class _SceneLook {
  const _SceneLook(this.headline, this.line, this.art);

  final String headline;
  final String? line;
  final Widget Function(_Beat beat, AppState state) art;
}

final _looks = <String, _SceneLook>{
  'escucha': _SceneLook(
    'Escucha',
    'Las calles tienen historias',
    (beat, _) => _StreetArt(beat: beat),
  ),
  'camina': _SceneLook(
    'Guarda el móvil y camina',
    'Al llegar, la historia empieza sola',
    (beat, _) => _WalkArt(beat: beat),
  ),
  'historias': _SceneLook(
    'Historias, no fechas',
    'Como un pódcast, donde estás',
    (beat, _) => _PodcastArt(beat: beat),
  ),
  'rincon': _SceneLook(
    'Un rincón, muchas historias',
    'Tú eliges cuál',
    (beat, state) => _LayersArt(beat: beat, topics: state.catalog.topics),
  ),
  'verdad': _SceneLook(
    'Sabes qué es verdad',
    'Cada historia lleva su sello',
    (beat, _) => _SealsArt(beat: beat),
  ),
  'ritmo': _SceneLook('A tu ritmo', 'Con el tiempo que tengas', (beat, _) => _FreeArt(beat: beat)),
  // Sin nombrar ciudad: la app irá sumando ciudades.
  'album': _SceneLook(
    '¿Empezamos?',
    'Cada parada, un cromo para tu álbum',
    (beat, state) => _AlbumArt(beat: beat, state: state),
  ),
};

/// Si no se puede leer la grabación: las mismas escenas, en silencio, unos
/// segundos cada una.
final _silentTimeline = IntroTimeline(
  audio: '',
  duration: 6.0 * _looks.length,
  scenes: [
    for (final (i, id) in _looks.keys.indexed)
      IntroScene(id: id, start: 6.0 * i, speech: (6.0 * i, 6.0 * i), text: ''),
  ],
  cues: const {},
);

/// En oscuro, la intro va como el modo recorrido, en negro con los botones en
/// lila; en claro, con los colores de la app (ver [_Palette]).
final ThemeData _darkTheme = () {
  final base = buildTourTheme();
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primaryContainer: AppColors.acento,
      onPrimaryContainer: AppColors.noche,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(
        backgroundColor: const WidgetStatePropertyAll(AppColors.acento),
        foregroundColor: const WidgetStatePropertyAll(AppColors.noche),
      ),
    ),
  );
}();

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final IntroPlayer _player = makeIntroPlayer();
  late final Ticker _ticker = createTicker(_tick);

  /// Segundo de la intro que se está viendo.
  final _time = ValueNotifier<double>(0);

  late final Future<bool> _ready = _prepare();
  IntroTimeline _timeline = _silentTimeline;
  bool _started = false;
  bool _running = false;
  bool _suspended = false;
  bool _done = false;
  bool _audio = false;
  bool _muted = false;
  bool? _captionsChoice;
  int _scene = 0;
  Duration _lastTick = Duration.zero;

  /// Tras saltar de escena, adónde va el audio, hasta que llega.
  double? _seekTo;
  double _seekWait = 0;

  bool get _captions => _captionsChoice ?? (_muted || !_audio);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_ready);
  }

  /// Lee la grabación y deja el audio cargado mientras se ve la portada.
  Future<bool> _prepare() async {
    final timeline = await IntroTimeline.load(rootBundle);
    if (timeline == null) return false;
    if (mounted) setState(() => _timeline = timeline);
    return _player.load(timeline.audio);
  }

  Future<void> _start({required bool sound}) async {
    if (_started) return;
    final audio = await _ready;
    if (!mounted || _started) return;
    setState(() {
      _started = true;
      _audio = audio;
      _muted = !sound;
    });
    if (audio) {
      _player.setMuted(!sound);
      _player.play();
    }
    _running = true;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (!_running) return;
    var t = _time.value + dt;
    final heard = _audio ? _player.position : null;
    if (heard != null) {
      final at = heard.inMicroseconds / 1e6;
      final target = _seekTo;
      _seekWait += dt;
      if (target == null || (at - target).abs() < 0.4 || _seekWait > 1.5) {
        _seekTo = null;
        t = at;
      }
    }
    // El audio puede quedarse a unas centésimas del final.
    if (t >= _timeline.duration - 0.25) {
      t = _timeline.duration;
      _running = false;
      _ticker.stop();
    }
    _time.value = t;
    final scene = _timeline.sceneAt(t);
    if (scene != _scene) setState(() => _scene = scene);
  }

  void _goTo(int i) {
    final target = _timeline.scenes[i].start + 0.02;
    if (_audio) {
      _player.seek(Duration(microseconds: (target * 1e6).round()));
      _seekTo = target;
      _seekWait = 0;
    }
    _time.value = target;
    setState(() => _scene = i);
  }

  void _next() {
    if (_scene + 1 < _timeline.scenes.length) _goTo(_scene + 1);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _running = false;
    _player.pause();
    widget.onDone();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _player.setMuted(_muted);
  }

  void _toggleCaptions() => setState(() => _captionsChoice = !_captions);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (!_running) return;
      _running = false;
      _suspended = true;
      _player.pause();
    } else if (state == AppLifecycleState.resumed && _suspended && !_done) {
      _suspended = false;
      _running = true;
      if (_audio) _player.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _time.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final brightness = Theme.of(context).brightness;
    return Theme(
      data: brightness == Brightness.dark ? _darkTheme : Theme.of(context),
      child: AnnotatedRegion(
        value: statusBarFor(brightness),
        child: Scaffold(
          body: SafeArea(
            child: AnimatedSwitcher(
              duration: reduced ? Duration.zero : const Duration(milliseconds: 450),
              child: _started
                  ? _Scenes(
                      key: const ValueKey('scenes'),
                      timeline: _timeline,
                      scene: _scene,
                      time: _time,
                      audio: _audio,
                      muted: _muted,
                      captions: _captions,
                      onNext: _next,
                      onFinish: _finish,
                      onMute: _toggleMute,
                      onCaptions: _toggleCaptions,
                    )
                  : _Cover(
                      key: const ValueKey('cover'),
                      onListen: () => _start(sound: true),
                      onSilent: () => _start(sound: false),
                      onSkip: _finish,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Portada: el nombre, los auriculares y la invitación a escuchar.
class _Cover extends StatelessWidget {
  const _Cover({super.key, required this.onListen, required this.onSilent, required this.onSkip});

  final VoidCallback onListen;
  final VoidCallback onSilent;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = _Palette.of(context);
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: TextButton(
              onPressed: onSkip,
              style: TextButton.styleFrom(foregroundColor: context.ink),
              child: const Text('Saltar'),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: PulseRings(
                      color: c.trail,
                      radius: 92,
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          color: AppColors.acento,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.ink, width: 1.5),
                        ),
                        child: Icon(Icons.headphones, size: 52, color: c.onAccent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: StampIn(
                      delay: const Duration(milliseconds: 250),
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: Text(appName.toUpperCase(), style: posterStyle(68)),
                      ),
                    ),
                  ),
                  Text('ANDA, MIRA, ESCUCHA', style: monoLabel(size: 13, color: context.inkSoft)),
                  const SizedBox(height: 32),
                  Text(
                    'Ponte los auriculares',
                    style: text.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Un minuto, con voz y sonido.',
                    style: text.bodyLarge?.copyWith(color: context.inkSoft),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: onListen,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Escuchar la intro'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: onSilent,
                style: TextButton.styleFrom(foregroundColor: context.ink),
                child: const Text('Verla sin sonido'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Las escenas: avance arriba, la animación, las palabras grandes, los
/// subtítulos si están puestos y el botón para seguir.
class _Scenes extends StatelessWidget {
  const _Scenes({
    super.key,
    required this.timeline,
    required this.scene,
    required this.time,
    required this.audio,
    required this.muted,
    required this.captions,
    required this.onNext,
    required this.onFinish,
    required this.onMute,
    required this.onCaptions,
  });

  final IntroTimeline timeline;
  final int scene;
  final ValueListenable<double> time;
  final bool audio;
  final bool muted;
  final bool captions;
  final VoidCallback onNext;
  final VoidCallback onFinish;
  final VoidCallback onMute;
  final VoidCallback onCaptions;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reduced = Motion.reduced(context);
    final current = timeline.scenes[scene];
    final look = _looks[current.id];
    final last = scene == timeline.scenes.length - 1;
    final text = Theme.of(context).textTheme;
    final c = _Palette.of(context);
    final line = look?.line;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: 'Escena ${scene + 1} de ${timeline.scenes.length}',
                  child: ExcludeSemantics(
                    child: ValueListenableBuilder(
                      valueListenable: time,
                      builder: (context, t, _) => _Progress(timeline: timeline, t: t),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              if (audio)
                IconButton(
                  tooltip: muted ? 'Activar el sonido' : 'Silenciar',
                  onPressed: onMute,
                  icon: Icon(muted ? Icons.volume_off : Icons.volume_up),
                ),
              IconButton(
                tooltip: captions ? 'Quitar los subtítulos' : 'Poner subtítulos',
                onPressed: onCaptions,
                isSelected: captions,
                icon: const Icon(Icons.closed_caption_off_outlined),
                selectedIcon: const Icon(Icons.closed_caption),
              ),
              Visibility(
                visible: !last,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                maintainInteractivity: false,
                maintainSemantics: false,
                child: TextButton(
                  onPressed: onFinish,
                  style: TextButton.styleFrom(foregroundColor: context.ink),
                  child: const Text('Saltar'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: last ? null : onNext,
            child: AnimatedSwitcher(
              duration: reduced ? Duration.zero : const Duration(milliseconds: 380),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(
                    begin: 0.96,
                    end: 1.0,
                  ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                  child: child,
                ),
              ),
              child: LayoutBuilder(
                key: ValueKey(current.id),
                builder: (context, box) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: box.maxHeight * 0.56,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                        child: ExcludeSemantics(
                          child: IgnorePointer(
                            child: look == null
                                ? const SizedBox.shrink()
                                : ValueListenableBuilder(
                                    valueListenable: time,
                                    builder: (context, t, _) => look.art(
                                      _Beat(
                                        t: t - current.start,
                                        start: current.start,
                                        cues: timeline.cues,
                                        reduced: reduced,
                                      ),
                                      state,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (look != null)
                              Semantics(
                                header: true,
                                child: MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: 1.3,
                                  child: Text(look.headline.toUpperCase(), style: posterStyle(46)),
                                ),
                              ),
                            if (line != null) ...[
                              const SizedBox(height: 8),
                              Text(line, style: text.bodyLarge?.copyWith(color: context.inkSoft)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (captions && current.text.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.edge),
            ),
            child: Text(current.text, style: TextStyle(fontSize: 15.5, height: 1.35, color: c.ink)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: SizedBox(
            width: double.infinity,
            child: last
                ? FilledButton(onPressed: onFinish, child: const Text('Empezar a explorar'))
                : OutlinedButton(
                    onPressed: onNext,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.ink,
                      minimumSize: const Size(64, 56),
                      shape: const StadiumBorder(),
                      side: BorderSide(color: c.ink, width: 1.5),
                    ),
                    child: const Text('Siguiente'),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Una barra por escena, que se llena mientras dura.
class _Progress extends StatelessWidget {
  const _Progress({required this.timeline, required this.t});

  final IntroTimeline timeline;
  final double t;

  @override
  Widget build(BuildContext context) {
    final c = _Palette.of(context);
    return Row(
      children: [
        for (var i = 0; i < timeline.scenes.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value:
                    ((t - timeline.scenes[i].start) /
                            (timeline.sceneEnd(i) - timeline.scenes[i].start))
                        .clamp(0.0, 1.0),
                minHeight: 4,
                color: c.ink,
                backgroundColor: c.track,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// El tiempo dentro de una escena y los momentos en que el narrador dice
/// cada cosa, para animarla justo entonces.
class _Beat {
  const _Beat({required this.t, required this.start, required this.cues, required this.reduced});

  /// Segundos desde que empezó la escena.
  final double t;

  /// Segundo de la intro en que empezó.
  final double start;
  final Map<String, double> cues;

  /// Con «quitar animaciones»: cada cosa aparece en su momento, sin moverse.
  final bool reduced;

  /// Segundo de la escena en que se dice [cue] ([fallback] si la grabación
  /// no lo marca).
  double at(String cue, double fallback) => switch (cues[cue]) {
    final at? => at - start,
    null => fallback,
  };

  /// Avance de 0 a 1 de algo que empieza en el segundo [from] de la escena y
  /// dura [length].
  double p(double from, [double length = 0.56]) =>
      reduced ? (t >= from ? 1 : 0) : ((t - from) / length).clamp(0.0, 1.0);
}

// ----- 1. Escucha: una calle y las historias que guarda -----

class _StreetArt extends StatelessWidget {
  const _StreetArt({required this.beat});

  final _Beat beat;

  static const _stories = [
    (Icons.graphic_eq, AppColors.amarillo),
    (Icons.auto_stories_outlined, AppColors.coral),
    (Icons.favorite_border, AppColors.lima),
    (Icons.history_edu, AppColors.celeste),
    (Icons.record_voice_over_outlined, AppColors.lila),
  ];

  @override
  Widget build(BuildContext context) {
    final pop = beat.at('historias', 3.4) - 0.5;
    final c = _Palette.of(context);
    return _Panel(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final street = _streetPath(size);
          final metric = street.computeMetrics().first;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _DotTrailPainter(
                    path: street,
                    progress: Motion.drawCurve.transform(beat.p(0.2, 2.2)),
                    ink: c.faint,
                    band: c.street,
                  ),
                ),
              ),
              for (final (i, (icon, color)) in _stories.indexed)
                if (metric.getTangentForOffset(metric.length * (0.12 + 0.19 * i))?.position
                    case final spot?)
                  Positioned(
                    left: spot.dx - 22,
                    top: spot.dy - 50,
                    child: StampFrame(
                      progress: beat.p(pop + 0.22 * i, 0.5),
                      child: _Badge(icon: icon, color: color, size: 44),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  static Path _streetPath(Size s) => Path()
    ..moveTo(s.width * 0.04, s.height * 0.8)
    ..cubicTo(
      s.width * 0.3,
      s.height * 0.98,
      s.width * 0.32,
      s.height * 0.4,
      s.width * 0.52,
      s.height * 0.5,
    )
    ..cubicTo(
      s.width * 0.72,
      s.height * 0.6,
      s.width * 0.7,
      s.height * 0.26,
      s.width * 0.96,
      s.height * 0.3,
    );
}

// ----- 2. Guarda el móvil y camina -----

class _WalkArt extends StatelessWidget {
  const _WalkArt({required this.beat});

  final _Beat beat;

  @override
  Widget build(BuildContext context) {
    final setOff = beat.at('camina', 3.6) - 0.5;
    final arrive = beat.at('empieza', 6.2) - 0.3;
    final walk = Motion.drawCurve.transform(beat.p(setOff, math.max(0.5, arrive - setOff)));
    final c = _Palette.of(context);
    return _Panel(
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _WalkPainter(walk: walk, ring: beat.p(arrive, 2.8), colors: c),
            ),
          ),
          Positioned(
            left: 16,
            top: 16,
            child: StampFrame(
              progress: beat.p(beat.at('auriculares', 1.6) - 0.3),
              child: const _Badge(icon: Icons.headphones, color: AppColors.lila, size: 48),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: RiseFrame(
              progress: beat.p(arrive + 0.2, 0.42),
              child: const Sticker(
                label: 'Empieza la historia',
                color: AppColors.lila,
                icon: Icons.graphic_eq,
                angle: 0.04,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalkPainter extends CustomPainter {
  _WalkPainter({required this.walk, required this.ring, required this.colors});

  /// Cuánto se ha caminado (0 a 1).
  final double walk;

  /// Ondas de la llegada (0 a 1).
  final double ring;
  final _Palette colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final from = Offset(w * 0.14, h * 0.82);
    final to = Offset(w * 0.74, h * 0.4);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(w * 0.42, h * 0.92, w * 0.3, h * 0.4, w * 0.52, h * 0.48)
      ..cubicTo(w * 0.62, h * 0.52, w * 0.66, h * 0.36, to.dx, to.dy);
    // El camino que queda, tenue; el andado, en lila.
    canvas.drawPath(
      path,
      Paint()
        ..color = colors.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final done = partialPath(path, walk);
    canvas.drawPath(
      done,
      Paint()
        ..color = colors.trail
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    // La parada, que se enciende al llegar.
    canvas.drawCircle(to, 12, Paint()..color = ring > 0 ? AppColors.acento : colors.faint);
    canvas.drawCircle(to, 5, Paint()..color = colors.onAccent);
    // Ondas al llegar: dos latidos que se apagan.
    if (ring > 0 && ring < 1) {
      for (final offset in [0.0, 0.5]) {
        final k = ring * 2 - offset;
        if (k < 0 || k >= 2) continue;
        final phase = k - k.floorToDouble();
        canvas.drawCircle(
          to,
          15 + 50 * Curves.easeOutCubic.transform(phase),
          Paint()
            ..color = colors.trail.withValues(alpha: 0.75 * (1 - phase))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }
    // Quien camina.
    if (walk < 1) {
      final tip = done.computeMetrics().fold<Offset?>(
        null,
        (_, m) => m.getTangentForOffset(m.length)?.position,
      );
      final at = tip ?? from;
      canvas
        ..drawCircle(at, 9, Paint()..color = colors.walker)
        ..drawCircle(
          at,
          9,
          Paint()
            ..color = colors.trail
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }
  }

  @override
  bool shouldRepaint(_WalkPainter old) =>
      old.walk != walk || old.ring != ring || old.colors != colors;
}

// ----- 3. Historias, no fechas: como un pódcast -----

class _PodcastArt extends StatelessWidget {
  const _PodcastArt({required this.beat});

  final _Beat beat;

  @override
  Widget build(BuildContext context) {
    final speech = beat.at('escenas', 1.6) - 1.2;
    final c = _Palette.of(context);
    final stickers = [
      (
        'escenas',
        'Escenas',
        Icons.theater_comedy_outlined,
        AppColors.coral,
        const Alignment(-0.95, -0.8),
        -0.08,
      ),
      (
        'voces',
        'Voces',
        Icons.record_voice_over_outlined,
        AppColors.amarillo,
        const Alignment(0.95, -0.25),
        0.06,
      ),
      ('sonido', 'Sonido', Icons.graphic_eq, AppColors.lima, const Alignment(-0.85, 0.85), 0.04),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final size = math.min(box.maxWidth * 0.58, box.maxHeight * 0.82);
        return Stack(
          alignment: Alignment.center,
          children: [
            PulseFrame(
              value: beat.p(speech, 5.6),
              color: c.trail,
              child: SizedBox.square(dimension: size * 1.3),
            ),
            StampFrame(
              progress: beat.p(0.3),
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ClipPath(
                      clipper: BlobClipper(BlobKind.flower, seed: 3),
                      child: ColoredBox(color: AppColors.acento),
                    ),
                    CustomPaint(
                      painter: _BlobEdgePainter(kind: BlobKind.flower, seed: 3, color: c.ink),
                    ),
                    FractionallySizedBox(
                      widthFactor: 0.46,
                      heightFactor: 0.46,
                      child: FittedBox(child: Icon(Icons.headphones, color: c.onAccent)),
                    ),
                  ],
                ),
              ),
            ),
            for (final (cue, label, icon, color, align, angle) in stickers)
              Align(
                alignment: align,
                child: StampFrame(
                  progress: beat.p(beat.at(cue, 2) - 0.2),
                  child: Sticker(label: label, icon: icon, color: color, angle: angle),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ----- 4. Un rincón, muchas historias -----

class _LayersArt extends StatelessWidget {
  const _LayersArt({required this.beat, required this.topics});

  final _Beat beat;
  final List<Topic> topics;

  /// Lo que nombra el narrador y la temática del catálogo que le toca.
  static const _named = [
    ('leyendas', 'misterio'),
    ('amores', 'amor-y-palabra'),
    ('oficios', 'oficios-y-sabores'),
    ('misiones', 'en-familia'),
  ];

  @override
  Widget build(BuildContext context) {
    // Cada palabra, con su temática; si el catálogo no la tiene, otra.
    final left = [...topics];
    final shown = <(String, Topic)>[];
    for (final (cue, id) in _named) {
      final topic = left.where((t) => t.id == id).firstOrNull ?? left.firstOrNull;
      if (topic == null) break;
      left.remove(topic);
      shown.add((cue, topic));
    }
    final choose = beat.at('eliges', 6) - 0.2;
    final c = _Palette.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final s = math.min(w * 0.44, h * 0.52);
        final spots = [
          (Offset(w * 0.02, h * 0.0), s, BlobKind.flower, -0.12),
          (Offset(w * 0.98 - s * 0.92, h * 0.03), s * 0.92, BlobKind.pebble, 0.1),
          (Offset(w * 0.06, h * 1.0 - s * 0.9), s * 0.9, BlobKind.squircle, -0.05),
          (Offset(w * 0.96 - s * 0.86, h * 0.99 - s * 0.86), s * 0.86, BlobKind.flower, 0.08),
        ];
        final center = Offset(w * 0.5, h * 0.5);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (cue, topic)) in shown.indexed)
              Positioned(
                left: spots[i].$1.dx,
                top: spots[i].$1.dy,
                width: spots[i].$2,
                height: spots[i].$2,
                child: StampFrame(
                  progress: beat.p(beat.at(cue, 0.6 + 1.0 * i) - 0.25),
                  ink: c.ink,
                  child: Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      Transform.rotate(
                        angle: spots[i].$4,
                        child: _OutlinedBlob(topic: topic, kind: spots[i].$3, seed: i + 1),
                      ),
                      // El nombre puede salirse un poco de la mancha y, si
                      // aun así no cabe, se encoge.
                      Align(
                        alignment: const Alignment(0, 0.95),
                        child: OverflowBox(
                          maxWidth: spots[i].$2 * 1.3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Sticker(
                              label: topic.name,
                              color: AppColors.tint(topic.color),
                              angle: i.isEven ? -0.05 : 0.05,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // Tú eliges: un camino que llega a una.
            Positioned.fill(
              child: CustomPaint(
                painter: _DotTrailPainter(
                  path: Path()
                    ..moveTo(w * 0.02, h * 0.56)
                    ..cubicTo(w * 0.24, h * 0.7, w * 0.3, h * 0.36, center.dx, center.dy),
                  progress: Motion.drawCurve.transform(beat.p(choose, 1.0)),
                  ink: c.ink,
                  band: c.band,
                ),
              ),
            ),
            Positioned(
              left: center.dx - 22,
              top: center.dy - 40,
              child: StampFrame(
                progress: beat.p(choose + 0.9),
                child: Icon(Icons.where_to_vote, size: 44, color: c.ink),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Mancha de una temática con borde, como las portadas.
class _OutlinedBlob extends StatelessWidget {
  const _OutlinedBlob({required this.topic, required this.kind, required this.seed});

  final Topic topic;
  final BlobKind kind;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        TopicArt(topic: topic, kind: kind, seed: seed),
        CustomPaint(
          painter: _BlobEdgePainter(kind: kind, seed: seed, color: _Palette.of(context).ink),
        ),
      ],
    );
  }
}

class _BlobEdgePainter extends CustomPainter {
  _BlobEdgePainter({required this.kind, required this.seed, required this.color});

  final BlobKind kind;
  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      blobPath(kind, size, seed: seed),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_BlobEdgePainter old) =>
      old.kind != kind || old.seed != seed || old.color != color;
}

// ----- 5. Sabes qué es verdad -----

class _SealsArt extends StatelessWidget {
  const _SealsArt({required this.beat});

  final _Beat beat;

  static const _said = [
    ('documentado', Nature.documented),
    ('leyenda', Nature.legend),
    ('inventado', Nature.fiction),
  ];

  @override
  Widget build(BuildContext context) {
    final c = _Palette.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = math.min(box.maxWidth / 3.5, box.maxHeight * 0.5);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (final (i, (cue, nature)) in _said.indexed)
              Padding(
                // El del medio, más arriba.
                padding: EdgeInsets.only(bottom: i == 1 ? size * 0.4 : 0),
                child: StampFrame(
                  progress: beat.p(beat.at(cue, 2.0 + 0.9 * i) - 0.33),
                  ink: c.ink,
                  child: SizedBox(
                    width: size * 1.1,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.rotate(
                          angle: (i - 1) * 0.1,
                          child: Container(
                            width: size,
                            height: size,
                            padding: EdgeInsets.all(size * 0.13),
                            decoration: BoxDecoration(
                              color: AppColors.papel,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.ink, width: 1.5),
                            ),
                            child: Seal(nature, size: size * 0.74, color: AppColors.tinta),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          nature.label.toUpperCase(),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: monoLabel(size: 11, color: c.ink),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ----- 6. A tu ritmo -----

class _FreeArt extends StatelessWidget {
  const _FreeArt({required this.beat});

  final _Beat beat;

  static const _without = [('horarios', Icons.schedule), ('grupos', Icons.groups_outlined)];

  @override
  Widget build(BuildContext context) {
    final time = beat.at('tiempo', 4.0) - 0.3;
    final c = _Palette.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = math.min(box.maxWidth / 4, box.maxHeight * 0.4);
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final (i, (cue, icon)) in _without.indexed)
                  StampFrame(
                    progress: beat.p(beat.at(cue, 0.4 + 0.9 * i) - 0.3),
                    child: SizedBox.square(
                      dimension: size,
                      child: CustomPaint(
                        // Tachado, en cuanto se ha dicho.
                        foregroundPainter: _StrikePainter(
                          progress: beat.p(beat.at(cue, 0.4 + 0.9 * i) + 0.3, 0.3),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: c.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.ink, width: 1.5),
                          ),
                          child: FractionallySizedBox(
                            widthFactor: 0.5,
                            heightFactor: 0.5,
                            child: FittedBox(child: Icon(icon, color: c.ink)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            // El tiempo que tengas, como al crear una ruta.
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, m) in const [45, 60, 90, 120].indexed)
                  RiseFrame(
                    progress: beat.p(time + 0.12 * i, 0.42),
                    child: PopPill(label: '$m min', selected: m == 60, onTap: () {}),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StrikePainter extends CustomPainter {
  _StrikePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final from = Offset(size.width * 0.16, size.height * 0.16);
    final to = Offset(size.width * 0.84, size.height * 0.84);
    canvas.drawLine(
      from,
      Offset.lerp(from, to, Curves.easeOut.transform(progress))!,
      Paint()
        ..color = AppColors.coral
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_StrikePainter old) => old.progress != progress;
}

// ----- 7. Cada parada, un cromo. ¿Empezamos? -----

/// Cromos de verdad del álbum, con su ilustración de Flow si ya la tienen.
/// El primero llega a lápiz (escuchado desde otro sitio) y se pone en color
/// (escuchado allí); los otros dos llegan en color, con su acabado, y al
/// final se pega una pegatina. Sin nombrar la ciudad: la intro vale para
/// todas.
class _AlbumArt extends StatelessWidget {
  const _AlbumArt({required this.beat, required this.state});

  final _Beat beat;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final c = _Palette.of(context);
    final cities = state.collection().cities;
    final album = cities.isEmpty ? null : state.albumOf(cities.first);
    final slots = [for (final p in album?.pages ?? const <AlbumPage>[]) ...p.slots];
    // Con dibujo antes que sin él; el primero, con brillo, para que se vea
    // el paso del lápiz al color; los otros, de temáticas distintas y, si
    // puede ser, con dos acabados distintos (antes eso que otra temática).
    final drawn = [...slots.where((s) => s.art != null), ...slots.where((s) => s.art == null)];
    final picks = <AlbumSlot>[];
    final topics = <String>{};
    void pick(bool Function(AlbumSlot s) ok, {bool anyTopic = false}) {
      for (final s in drawn) {
        if (picks.length == 3) return;
        if (!ok(s) || picks.contains(s) || (!anyTopic && topics.contains(s.topic.id))) continue;
        picks.add(s);
        topics.add(s.topic.id);
        return;
      }
    }

    bool drawnWith(AlbumSlot s, bool shine) => s.art != null && (s.finish == Finish.shine) == shine;
    pick((s) => drawnWith(s, true));
    pick((s) => drawnWith(s, false));
    pick((s) => drawnWith(s, false) && picks.every((p) => p.finish != s.finish));
    pick((s) => drawnWith(s, false) && picks.every((p) => p.finish != s.finish), anyTopic: true);
    pick((s) => drawnWith(s, false));
    pick((s) => s.art != null);
    while (picks.length < 3 && picks.length < drawn.length) {
      final before = picks.length;
      pick((_) => true);
      if (picks.length == before) break;
    }
    final sticker =
        album?.stickers.where((s) => s.art != null).firstOrNull ?? album?.stickers.firstOrNull;

    // Al ritmo de la frase: el primer cromo, a lápiz, en «parada que
    // escuches»; los otros dos, en «un cromo para tu álbum»; el primero se
    // colorea en «en color» y la pegatina se pega en «pegatinas».
    final cromo = beat.at('cromo', 3.0);
    final lands = [beat.at('escuches', 2.0) - 0.5, cromo - 0.25, cromo + 0.35];
    final colorAt = beat.at('color', 4.7) - 0.15;
    final stickAt = beat.at('pegatinas', 7.5) - 0.25;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final cw = math.min(w * 0.29, h * 0.62 / 1.4);
        final ch = cw * 1.4;
        final gap = (w - cw * 3) / 4;
        final ss = cw * 0.95;
        // Los cromos arriba y la pegatina debajo, sin tapar ninguno.
        final top = math.max(0.0, (h - ch - ss - 56) * 0.4);
        final spots = [
          Offset(gap, top + ch * 0.08),
          Offset(gap * 2 + cw, top - ch * 0.04),
          Offset(gap * 3 + cw * 2, top + ch * 0.1),
        ];
        Widget card(AlbumSlot s, CromoState look) => CromoCard(
          number: s.number,
          title: s.stop.title,
          topic: s.topic,
          state: look,
          art: s.art?.asset,
          finish: s.finish,
          width: cw,
        );
        final colored = beat.p(colorAt, 0.8);
        final stuck = beat.p(stickAt, 0.45);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, s) in picks.indexed)
              Positioned(
                left: spots[i].dx,
                top: spots[i].dy,
                child: _Land(
                  progress: beat.p(lands[i], 0.5),
                  child: i == 0
                      ? Stack(
                          children: [
                            card(s, CromoState.sketch),
                            Opacity(opacity: colored, child: card(s, CromoState.color)),
                          ],
                        )
                      : card(s, CromoState.color),
                ),
              ),
            if (picks.isNotEmpty)
              Positioned(
                left: spots[0].dx - 6,
                width: cw + 12,
                top: spots[0].dy + ch + 14,
                child: Opacity(
                  opacity: beat.p(lands[0] + 0.3, 0.4),
                  child: Text(
                    colored < 0.5 ? 'A LÁPIZ, DESDE LEJOS' : 'EN COLOR, ALLÍ',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: monoLabel(size: 11, color: c.ink),
                  ),
                ),
              ),
            if (sticker != null)
              Positioned(
                left: (spots[1].dx + spots[2].dx + cw - ss) / 2,
                top: top + ch * 1.1 + 20,
                child: _Land(
                  progress: stuck,
                  child: Column(
                    children: [
                      Transform.rotate(
                        angle: 0.12,
                        child: StickerArt(
                          sticker: AlbumSticker(
                            id: sticker.id,
                            title: sticker.title,
                            how: sticker.how,
                            earned: true,
                            topic: sticker.topic,
                            level: sticker.level,
                            place: sticker.place,
                            art: sticker.art,
                            finish: sticker.finish,
                            shape: sticker.shape,
                          ),
                          size: ss,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Y PEGATINAS', style: monoLabel(size: 11, color: c.ink)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Algo que se pega en la página: cae un poco desde arriba, algo más
/// grande, y se asienta.
class _Land extends StatelessWidget {
  const _Land({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0) return Opacity(opacity: 0, child: child);
    final e = Curves.easeOutBack.transform(progress);
    return Opacity(
      opacity: Curves.easeOut.transform(progress),
      child: Transform.translate(
        offset: Offset(0, (1 - e) * -26),
        child: Transform.scale(scale: 1.12 - 0.12 * e, child: child),
      ),
    );
  }
}

// ----- Piezas comunes -----

/// Los colores de la intro. En oscuro, los del modo recorrido: negro, tinta
/// clara y lila. En claro, los de la app: rosa, papel blanco, tinta y el lila
/// más oscuro para los trazos finos, que el lila claro apenas se ve sobre
/// blanco. Las pegatinas, los sellos y las temáticas no cambian.
class _Palette {
  const _Palette({
    required this.ink,
    required this.faint,
    required this.card,
    required this.edge,
    required this.dot,
    required this.track,
    required this.band,
    required this.street,
    required this.trail,
    required this.walker,
    required this.onAccent,
  });

  /// Textos, iconos, bordes y trazos principales.
  final Color ink;

  /// Lo apagado: la calle de puntos, la parada sin encender.
  final Color faint;

  /// Fondo de los recuadros, de los subtítulos y de los círculos.
  final Color card;

  /// Borde de los recuadros y de los subtítulos.
  final Color edge;

  /// Puntos de la retícula de los recuadros.
  final Color dot;

  /// Lo que falta: el avance por llenar y el camino por andar.
  final Color track;

  /// Franja bajo el camino de «tú eliges», del color del fondo.
  final Color band;

  /// Franja bajo la calle de puntos, dentro del recuadro.
  final Color street;

  /// Lo andado, las ondas y los latidos.
  final Color trail;

  /// Quien camina.
  final Color walker;

  /// Iconos y huecos sobre el lila.
  final Color onAccent;

  static const dark = _Palette(
    ink: AppColors.claro,
    faint: AppColors.claroApagado,
    card: AppColors.nocheAlta,
    edge: AppColors.nocheBorde,
    dot: AppColors.punto,
    track: AppColors.nocheBorde,
    band: AppColors.noche,
    street: AppColors.nocheTenue,
    trail: AppColors.acento,
    walker: AppColors.claro,
    onAccent: AppColors.noche,
  );

  static const light = _Palette(
    ink: AppColors.tinta,
    faint: AppColors.tintaSuave,
    card: AppColors.papel,
    edge: AppColors.linea,
    dot: AppColors.rosaSombra,
    track: AppColors.rosaSombra,
    band: AppColors.rosa,
    street: AppColors.rosa,
    trail: AppColors.acentoBorde,
    walker: AppColors.papel,
    onAccent: AppColors.tinta,
  );

  static _Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Recuadro de retícula de puntos, como el modo recorrido.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = _Palette.of(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.edge, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DotGrid(color: c.card, dot: c.dot, child: child),
      ),
    );
  }
}

/// Círculo de color con un icono, como una pegatina redonda.
class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color, required this.size});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.tinta, width: 1.5),
      ),
      child: Icon(icon, size: size * 0.5, color: AppColors.tinta),
    );
  }
}

/// Camino de puntos sobre una franja, que se dibuja hasta [progress].
class _DotTrailPainter extends CustomPainter {
  _DotTrailPainter({
    required this.path,
    required this.progress,
    required this.ink,
    required this.band,
  });

  final Path path;
  final double progress;
  final Color ink;
  final Color band;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final drawn = partialPath(path, progress);
    canvas.drawPath(
      drawn,
      Paint()
        ..color = band
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    final dot = Paint()..color = ink;
    for (final m in drawn.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        final p = m.getTangentForOffset(d)?.position;
        if (p != null) canvas.drawCircle(p, 2.6, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_DotTrailPainter old) =>
      old.progress != progress || old.ink != ink || old.band != band || old.path != path;
}
