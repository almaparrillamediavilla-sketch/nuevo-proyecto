import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app.dart' show appName;
import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/content/models.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/seal.dart';
import '../../core/ui/stamp.dart';
import '../../core/ui/theme.dart';

/// Bienvenida de la primera vez, como un pequeño tutorial: qué es la app, en
/// qué se distingue de otras formas de conocer una ciudad (sin nombrar a
/// nadie), cómo funciona una ruta, qué hay en cada pestaña y el pasaporte.
/// Se puede saltar en cualquier momento y volver a ver desde Ajustes.
///
/// Cada página tiene una animación que se reproduce una vez al llegar a ella
/// y cuenta lo mismo que el texto: capas que se superponen, sellos de
/// verdad, un paseo que llega a su sitio, las pestañas y los sellos del
/// pasaporte.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onDone});

  /// Al saltarla o terminarla.
  final VoidCallback onDone;

  static const pages = 5;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == WelcomePage.pages - 1) {
      widget.onDone();
      return;
    }
    if (Motion.reduced(context)) {
      _pages.jumpToPage(_page + 1);
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final last = _page == WelcomePage.pages - 1;
    final pages = <Widget>[
      _HelloPage(state: state, play: _page == 0),
      _WhyPage(play: _page == 1),
      _WalkPage(play: _page == 2),
      _TabsPage(play: _page == 3),
      _PassportPage(state: state, play: _page == 4),
    ];
    return AnnotatedRegion(
      value: statusBarFor(Theme.of(context).brightness),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        label: 'Página ${_page + 1} de ${WelcomePage.pages}',
                        excludeSemantics: true,
                        child: Text(
                          '${_page + 1} / ${WelcomePage.pages}',
                          style: monoLabel(color: context.inkSoft),
                        ),
                      ),
                    ),
                    // Mismo sitio en todas las páginas; en la última no hace
                    // falta.
                    Visibility(
                      visible: !last,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: TextButton(
                        onPressed: widget.onDone,
                        style: TextButton.styleFrom(foregroundColor: context.ink),
                        child: const Text('Saltar'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: pages,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Row(
                  children: [
                    _Dots(count: WelcomePage.pages, current: _page),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton(
                        onPressed: _next,
                        child: Text(last ? 'Empezar a explorar' : 'Siguiente'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Puntos de página: el actual se alarga en píldora.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: Motion.quick,
              curve: Curves.easeOut,
              margin: const EdgeInsets.only(right: 6),
              width: i == current ? 22 : 9,
              height: 9,
              decoration: BoxDecoration(
                color: i == current ? context.chosen : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: context.ink, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Esqueleto de cada página: la animación arriba y el texto debajo, con
/// desplazamiento si la letra del móvil es grande.
class _Page extends StatelessWidget {
  const _Page({
    required this.art,
    required this.kicker,
    required this.title,
    required this.children,
  });

  final Widget art;
  final String kicker;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final artHeight = (box.maxHeight * 0.36).clamp(140.0, 300.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: artHeight,
              child: Padding(padding: const EdgeInsets.fromLTRB(24, 12, 24, 4), child: art),
            ),
            Expanded(
              // Un degradado abajo deja ver que el texto sigue.
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.9, 1],
                  colors: [Colors.white, Colors.white, Colors.transparent],
                ).createShader(rect),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kicker.toUpperCase(), style: monoLabel(color: context.inkSoft)),
                      const SizedBox(height: 8),
                      Semantics(
                        header: true,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.4,
                          child: Text(title.toUpperCase(), style: posterStyle(44)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...children,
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

/// Una idea con su icono (o su sello), en negrita lo principal.
class _Point extends StatelessWidget {
  const _Point({
    required this.lead,
    required this.title,
    required this.text,
    this.lit = false,
    this.boxed = false,
  });

  final Widget lead;
  final String title;
  final String text;

  /// Resaltada (en la página de las pestañas, la que se está enseñando).
  final bool lit;

  /// Con margen para el resaltado.
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Motion.quick,
      margin: EdgeInsets.only(bottom: boxed ? 6 : 12),
      padding: boxed ? const EdgeInsets.fromLTRB(10, 9, 12, 9) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: lit ? context.chosen : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lit ? context.chosenEdge : Colors.transparent, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: IconTheme.merge(
              data: IconThemeData(color: lit ? context.onChosen : context.ink, size: 24),
              child: lead,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: text),
                ],
              ),
              style: TextStyle(
                fontSize: 15.5,
                height: 1.4,
                color: lit ? context.onChosen : context.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ----- 1. Bienvenida: un lugar, muchas capas -----

class _HelloPage extends StatelessWidget {
  const _HelloPage({required this.state, required this.play});

  final AppState state;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final topics = state.catalog.topics;
    final city = state.city;
    final routes = state.playableRoutes.length;
    final body = Theme.of(context).textTheme.bodyLarge;
    return _Page(
      art: _LayersArt(topics: topics.take(3).toList(), play: play),
      kicker: 'Te damos la bienvenida a $appName',
      title: 'Anda, mira, escucha',
      children: [
        Text(
          'Un paseo que se convierte en una historia que solo se vive en ese lugar. '
          'Caminas con el móvil en el bolsillo y las calles te cuentan lo que no se '
          've a simple vista.',
          style: body,
        ),
        if (topics.length > 1) ...[
          const SizedBox(height: 12),
          Text('Y el mismo sitio se cuenta de muchas maneras:', style: body),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              for (final (i, t) in topics.indexed)
                Sticker(
                  label: t.name,
                  color: AppColors.tint(t.color),
                  angle: i.isEven ? -0.04 : 0.04,
                ),
            ],
          ),
        ],
        if (city != null && routes > 0) ...[
          const SizedBox(height: 12),
          Text(
            'En ${city.name}, ${routes == 1 ? 'una ruta' : '$routes rutas'} para empezar.',
            style: body,
          ),
        ],
      ],
    );
  }
}

/// Tres temáticas como capas que caen una encima de otra y un camino que las
/// cruza hasta un punto: la ciudad como palimpsesto.
class _LayersArt extends StatelessWidget {
  const _LayersArt({required this.topics, required this.play});

  final List<Topic> topics;
  final bool play;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final h = box.maxHeight;
          final s = math.min(w * 0.46, h * 0.62);
          final spots = [
            (Offset(w * 0.04, h * 0.04), s, BlobKind.flower, -0.12),
            (Offset(w * 0.96 - s * 0.9, h * 0.12), s * 0.9, BlobKind.pebble, 0.1),
            (Offset(w * 0.5 - s * 0.4, h * 0.98 - s * 0.8), s * 0.8, BlobKind.squircle, -0.05),
          ];
          return PlayOnce(
            play: play,
            duration: const Duration(milliseconds: 2600),
            builder: (context, t, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (i, topic) in topics.indexed)
                  Positioned(
                    left: spots[i].$1.dx,
                    top: spots[i].$1.dy,
                    width: spots[i].$2,
                    height: spots[i].$2,
                    child: StampIn(
                      play: play,
                      delay: Duration(milliseconds: 120 + 260 * i),
                      child: Transform.rotate(
                        angle: spots[i].$4,
                        child: _OutlinedBlob(topic: topic, kind: spots[i].$3, seed: i + 1),
                      ),
                    ),
                  ),
                // El paseo cruza las capas y llega a su sitio.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrailPainter(
                      progress: Motion.drawCurve.transform(interval(t, 0.4, 0.92)),
                      ink: context.ink,
                      halo: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                ),
                Positioned(
                  right: w * 0.02,
                  top: h * 0.62,
                  child: StampIn(
                    play: t >= 0.9,
                    child: Icon(Icons.where_to_vote, size: 40, color: context.ink),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Mancha de una temática con borde de tinta, como las portadas.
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
          painter: _BlobEdgePainter(kind: kind, seed: seed, color: AppColors.tinta),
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

/// Camino de puntos, de abajo a la izquierda hasta el punto de llegada.
class _TrailPainter extends CustomPainter {
  _TrailPainter({required this.progress, required this.ink, required this.halo});

  final double progress;
  final Color ink;
  final Color halo;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.02, h * 0.9)
      ..cubicTo(w * 0.3, h * 1.02, w * 0.22, h * 0.38, w * 0.5, h * 0.46)
      ..cubicTo(w * 0.76, h * 0.54, w * 0.66, h * 0.9, w * 0.92, h * 0.74);
    final drawn = partialPath(path, progress);
    canvas.drawPath(
      drawn,
      Paint()
        ..color = halo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    // Puntos como pasos.
    final dot = Paint()..color = ink;
    for (final m in drawn.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 11) {
        final p = m.getTangentForOffset(d)?.position;
        if (p != null) canvas.drawCircle(p, 2.6, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) =>
      old.progress != progress || old.ink != ink || old.halo != halo;
}

// ----- 2. En qué se distingue -----

class _WhyPage extends StatelessWidget {
  const _WhyPage({required this.play});

  final bool play;

  @override
  Widget build(BuildContext context) {
    return _Page(
      art: _SealsArt(play: play),
      kicker: 'Otra forma de conocer una ciudad',
      title: 'Historias, no fechas',
      children: const [
        _Point(
          lead: Icon(Icons.headphones),
          title: 'Como un pódcast, en la calle.',
          text: 'Historias narradas mientras caminas, no fechas leídas en voz alta.',
        ),
        _Point(
          lead: Icon(Icons.schedule),
          title: 'A tu hora y a tu ritmo.',
          text: 'Sin horario de grupo: empiezas cuando quieres y sigues otro día.',
        ),
        _Point(
          lead: Seal(Nature.documented, size: 26),
          title: 'Sabes qué es verdad.',
          text:
              'Cada historia lleva su sello: hecho documentado, leyenda, interpretación, '
              'recreación o ficción.',
        ),
        _Point(
          lead: Icon(Icons.visibility_outlined),
          title: 'Te enseña a mirar.',
          text: 'Te dice en qué fijarte, para que mires la calle y no la pantalla.',
        ),
      ],
    );
  }
}

/// Los cinco sellos de veracidad se estampan uno tras otro, en arco.
class _SealsArt extends StatelessWidget {
  const _SealsArt({required this.play});

  final bool play;

  @override
  Widget build(BuildContext context) {
    final natures = [
      for (final n in Nature.values)
        if (n.hasSeal) n,
    ];
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final h = box.maxHeight;
          final size = math.min(w / (natures.length + 0.6), h * 0.42);
          return Stack(
            children: [
              for (final (i, n) in natures.indexed)
                Positioned(
                  left: w / 2 + (i - (natures.length - 1) / 2) * size * 1.08 - size / 2,
                  // En arco: los del centro, más arriba.
                  top: h * 0.14 + math.pow(i - (natures.length - 1) / 2, 2) * size * 0.16,
                  width: size,
                  height: size,
                  child: StampIn(
                    play: play,
                    ink: AppColors.tinta,
                    delay: Duration(milliseconds: 150 + 230 * i),
                    child: Transform.rotate(
                      angle: (i.isEven ? -1 : 1) * 0.08,
                      child: Container(
                        padding: EdgeInsets.all(size * 0.14),
                        decoration: BoxDecoration(
                          color: AppColors.papel,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.tinta, width: 1.5),
                        ),
                        child: Seal(n, size: size * 0.7, color: AppColors.tinta),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: h * 0.08,
                child: Center(
                  child: RiseIn(
                    play: play,
                    delay: Duration(milliseconds: 300 + 230 * natures.length),
                    child: const Sticker(
                      label: 'Cada historia, su sello',
                      color: AppColors.amarillo,
                      icon: Icons.verified_outlined,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ----- 3. Cómo funciona una ruta -----

class _WalkPage extends StatelessWidget {
  const _WalkPage({required this.play});

  final bool play;

  @override
  Widget build(BuildContext context) {
    return _Page(
      art: _WalkArt(play: play),
      kicker: 'Así funciona una ruta',
      title: 'Guarda el móvil y camina',
      children: const [
        _Point(
          lead: _Step(1),
          title: 'Ponte los auriculares y elige una ruta.',
          text: 'Al empezar te pedimos la ubicación para saber cuándo llegas. No sale del móvil.',
        ),
        _Point(
          lead: _Step(2),
          title: 'Al llegar, el móvil vibra',
          text: 'y la historia empieza sola, sin sacarlo del bolsillo.',
        ),
        _Point(
          lead: _Step(3),
          title: '¿No avisa?',
          text:
              'Pulsa «Ya estoy aquí». Las pistas de los juegos en familia esperan '
              'siempre a ese botón.',
        ),
        _Point(
          lead: _Step(4),
          title: 'Para cuando quieras.',
          text: 'La ruta te espera en «Mis rutas». Todo funciona sin conexión.',
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.n);

  final int n;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.chosen,
        shape: BoxShape.circle,
        border: Border.all(color: context.chosenEdge, width: 1.5),
      ),
      child: Text(
        '$n',
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: context.onChosen),
      ),
    );
  }
}

/// El modo recorrido en pequeño: un punto camina por un trazo hasta la
/// parada, que avisa con unas ondas, y empieza la historia.
class _WalkArt extends StatelessWidget {
  const _WalkArt({required this.play});

  final bool play;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DotGrid(
          child: PlayOnce(
            play: play,
            duration: const Duration(milliseconds: 4200),
            builder: (context, t, _) {
              final walk = Motion.drawCurve.transform(interval(t, 0.05, 0.6));
              final arrived = t >= 0.6;
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _WalkPainter(walk: walk, ring: interval(t, 0.6, 1)),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    top: 14,
                    child: Text(
                      arrived ? 'HAS LLEGADO' : 'CAMINO DE LA PARADA',
                      style: monoLabel(color: AppColors.claroTenue),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 14,
                    child: RiseIn(
                      play: arrived,
                      child: const Sticker(
                        label: 'Empieza la historia',
                        color: AppColors.lila,
                        icon: Icons.graphic_eq,
                        angle: 0.04,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WalkPainter extends CustomPainter {
  _WalkPainter({required this.walk, required this.ring});

  /// Cuánto se ha caminado (0 a 1).
  final double walk;

  /// Ondas de la llegada (0 a 1).
  final double ring;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final from = Offset(w * 0.12, h * 0.82);
    final to = Offset(w * 0.74, h * 0.34);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(w * 0.42, h * 0.9, w * 0.3, h * 0.36, w * 0.52, h * 0.42)
      ..cubicTo(w * 0.62, h * 0.45, w * 0.66, h * 0.3, to.dx, to.dy);
    // El camino que queda, tenue; el andado, en lila.
    final rest = Paint()
      ..color = AppColors.nocheBorde
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, rest);
    final done = partialPath(path, walk);
    canvas.drawPath(
      done,
      Paint()
        ..color = AppColors.acento
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    // La parada.
    final pinPaint = Paint()..color = ring > 0 ? AppColors.acento : AppColors.claroApagado;
    canvas.drawCircle(to, 11, pinPaint);
    canvas.drawCircle(to, 4.5, Paint()..color = AppColors.noche);
    // Ondas al llegar: dos latidos que se apagan.
    if (ring > 0 && ring < 1) {
      for (final offset in [0.0, 0.5]) {
        final k = ring * 2 - offset;
        if (k < 0 || k >= 2) continue;
        final phase = k - k.floorToDouble();
        canvas.drawCircle(
          to,
          14 + 46 * Curves.easeOutCubic.transform(phase),
          Paint()
            ..color = AppColors.acento.withValues(alpha: 0.75 * (1 - phase))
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
        ..drawCircle(at, 9, Paint()..color = AppColors.claro)
        ..drawCircle(
          at,
          9,
          Paint()
            ..color = AppColors.acento
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }
  }

  @override
  bool shouldRepaint(_WalkPainter old) => old.walk != walk || old.ring != ring;
}

// ----- 4. Las cuatro pestañas -----

class _TabsPage extends StatelessWidget {
  const _TabsPage({required this.play});

  final bool play;

  static const _tabs = [
    (Icons.explore_outlined, Icons.explore, 'Explorar'),
    (Icons.place_outlined, Icons.place, 'Lugares'),
    (Icons.bookmark_outline, Icons.bookmark, 'Mis rutas'),
    (Icons.approval_outlined, Icons.approval, 'Pasaporte'),
  ];

  @override
  Widget build(BuildContext context) {
    return PlayOnce(
      play: play,
      duration: const Duration(milliseconds: 6000),
      builder: (context, t, _) {
        // Recorre las pestañas una a una y vuelve a Explorar, donde se empieza.
        final shown = t >= 1 || t == 0 ? null : (t * 4.4).floor().clamp(0, 3);
        final selected = shown ?? 0;
        return _Page(
          art: _TabsArt(tabs: _tabs, selected: selected),
          kicker: 'La app en cuatro pestañas',
          title: 'Encuentra tu ruta',
          children: [
            _Point(
              boxed: true,
              lit: shown == 0,
              lead: const Icon(Icons.explore_outlined),
              title: 'Explorar.',
              text:
                  'Busca y filtra rutas. O «Crear mi ruta»: dices cuánto tiempo tienes '
                  'y junta historias para ti.',
            ),
            _Point(
              boxed: true,
              lit: shown == 1,
              lead: const Icon(Icons.place_outlined),
              title: 'Lugares.',
              text: 'Cada sitio y las rutas que pasan por él.',
            ),
            _Point(
              boxed: true,
              lit: shown == 2,
              lead: const Icon(Icons.bookmark_outline),
              title: 'Mis rutas.',
              text: 'A medias, guardadas, creadas y terminadas.',
            ),
            _Point(
              boxed: true,
              lit: shown == 3,
              lead: const Icon(Icons.approval_outlined),
              title: 'Pasaporte.',
              text: 'Tus sellos, y en la rueda, los ajustes.',
            ),
          ],
        );
      },
    );
  }
}

/// Réplica de la barra de pestañas: la píldora salta de una a otra y arriba
/// se ve el icono de la que toca.
class _TabsArt extends StatelessWidget {
  const _TabsArt({required this.tabs, required this.selected});

  final List<(IconData, IconData, String)> tabs;
  final int selected;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipPath(
                        clipper: const BlobClipper(BlobKind.flower, seed: 2),
                        child: ColoredBox(color: context.chosen),
                      ),
                      CustomPaint(
                        painter: _BlobEdgePainter(
                          kind: BlobKind.flower,
                          seed: 2,
                          color: context.chosenEdge,
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: Motion.quick,
                        transitionBuilder: (child, a) => ScaleTransition(
                          scale: CurvedAnimation(parent: a, curve: Motion.stampCurve),
                          child: child,
                        ),
                        child: FractionallySizedBox(
                          key: ValueKey(selected),
                          widthFactor: 0.42,
                          heightFactor: 0.42,
                          child: FittedBox(child: Icon(tabs[selected].$2, color: context.onChosen)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: PopNavBar(
                selected: selected,
                onSelect: (_) {},
                items: [for (final (icon, filled, label) in tabs) PopNavItem(icon, filled, label)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----- 5. Pasaporte y privacidad -----

class _PassportPage extends StatelessWidget {
  const _PassportPage({required this.state, required this.play});

  final AppState state;
  final bool play;

  @override
  Widget build(BuildContext context) {
    return _Page(
      art: _StampsArt(state: state, play: play),
      kicker: 'Tu pasaporte',
      title: 'Cada parada, un sello',
      children: [
        Text(
          'Escucha una parada entera y se estampa su sello, distinto en cada lugar. '
          'El pasaporte guarda las ciudades y las rutas por las que has pasado, y el '
          'siguiente sello que puedes conseguir.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 14),
        const _Point(
          lead: Icon(Icons.lock_outline),
          title: 'Sin cuenta, sin anuncios y sin conexión.',
          text: 'Tus sellos, tus rutas y tu ubicación se quedan en tu móvil.',
        ),
      ],
    );
  }
}

/// Tres sellos de verdad, de tres rutas distintas, que se estampan sobre
/// papel uno tras otro.
class _StampsArt extends StatelessWidget {
  const _StampsArt({required this.state, required this.play});

  final AppState state;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final city = (state.city?.name ?? '').toUpperCase();
    final picks = <(StampDesign, StopContent)>[];
    final seen = <String>{};
    for (final r in state.playableRoutes) {
      if (picks.length == 3) break;
      if (!seen.add(r.entry.topic.id) || r.content.stops.isEmpty) continue;
      final stop = r.content.stops.first;
      if (state.stampDesignOf(stop.id) case final design?) picks.add((design, stop));
    }
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final h = box.maxHeight;
          final size = math.min(w * 0.4, h * 0.78);
          final spots = [
            Offset(w * 0.5 - size * 1.08, h * 0.16),
            Offset(w * 0.5 - size / 2, h * 0.02),
            Offset(w * 0.5 + size * 0.08, h * 0.2),
          ];
          return Stack(
            children: [
              for (final (i, (design, stop)) in picks.indexed)
                Positioned(
                  left: spots[i].dx,
                  top: spots[i].dy,
                  width: size,
                  height: size,
                  child: StampIn(
                    play: play,
                    ink: design.ink,
                    delay: Duration(milliseconds: 200 + 380 * i),
                    child: Container(
                      padding: EdgeInsets.all(size * 0.07),
                      decoration: BoxDecoration(
                        color: AppColors.papel,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.tinta, width: 1.5),
                      ),
                      child: StampArt(design: design, number: stop.number, footer: city),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
