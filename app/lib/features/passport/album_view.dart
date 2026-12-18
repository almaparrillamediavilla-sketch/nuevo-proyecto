import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/album.dart';
import '../../core/app_state.dart';
import '../../core/content/catalog.dart' show RouteEntry;
import '../../core/content/photos.dart';
import '../../core/ui/album_scene.dart';
import '../../core/ui/cromo.dart';
import '../../core/ui/finish.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/pop.dart' show BlobClipper, BlobKind, blobPath;
import '../../core/ui/route_seal.dart';
import '../../core/ui/stamp.dart' show stableHash;
import '../../core/ui/theme.dart';
import '../explore/explore_hero.dart' show cityPhotos;
import '../explore/explore_page.dart';
import 'passport_page.dart' show longDate;

/// Abre el álbum de una ciudad: en la portada, en la página de una ruta o
/// en la de las pegatinas.
Future<void> openAlbum(
  BuildContext context,
  String cityId, {
  String? routeId,
  bool stickers = false,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => AlbumView(cityId: cityId, routeId: routeId, stickers: stickers),
  ),
);

/// «2 cromos nuevos y 1 pegatina nueva».
String albumNewsLine(CityAlbum a) {
  final cromos = a.news - a.newStickers;
  final stickers = a.newStickers;
  return [
    if (cromos > 0) cromos == 1 ? '1 cromo nuevo' : '$cromos cromos nuevos',
    if (stickers > 0) stickers == 1 ? '1 pegatina nueva' : '$stickers pegatinas nuevas',
  ].join(' y ');
}

/// El álbum de cromos de una ciudad, página a página, como uno de papel:
/// portada, una página por ruta con un hueco por parada y su sello, y al
/// final las pegatinas. El papel es papel también en el modo oscuro.
///
/// Lo nuevo lleva su marca hasta que se cierra el álbum después de ver su
/// página.
class AlbumView extends StatefulWidget {
  const AlbumView({super.key, required this.cityId, this.routeId, this.stickers = false});

  final String cityId;
  final String? routeId;
  final bool stickers;

  @override
  State<AlbumView> createState() => _AlbumViewState();
}

class _AlbumViewState extends State<AlbumView> {
  PageController? _pages;
  int _page = 0;
  AppState? _state;
  CityAlbum? _album;

  /// Lo nuevo que se ha visto en esta visita: deja de serlo al cerrar.
  final _viewed = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.of(context);
  }

  @override
  void dispose() {
    _pages?.dispose();
    final state = _state;
    final ids = {..._viewed};
    // Después de desmontar: avisar ahora reconstruiría otras pantallas en
    // mitad del cierre.
    if (state != null && ids.isNotEmpty) scheduleMicrotask(() => state.markSeen(ids));
    super.dispose();
  }

  void _see(CityAlbum album, int i) {
    if (i > 0 && i <= album.pages.length) {
      _viewed.addAll([
        for (final s in album.pages[i - 1].slots)
          if (s.isNew) s.seenKey,
      ]);
    } else if (i == album.pages.length + 1) {
      _viewed.addAll([
        for (final s in album.stickers)
          if (s.isNew) s.id,
      ]);
    }
  }

  Future<void> _go(int to) async {
    if (Motion.reduced(context)) {
      _pages!.jumpToPage(to);
    } else {
      await _pages!.animateToPage(
        to,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Pasa a la página de otro cromo y lo abre.
  Future<void> _openSlot(AlbumSlot s) async {
    final album = _album;
    if (album == null) return;
    final i = album.pages.indexWhere((p) => p.seal.entry.id == s.seal.entry.id);
    if (i < 0) return;
    await _go(i + 1);
    if (!mounted) return;
    final now = _album ?? album;
    final slot = now.pages[i].slots.where((x) => x.stop.id == s.stop.id).firstOrNull ?? s;
    await showCromo(context, slot, album: now, onOpen: _openSlot);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final city = state.collection().cityOf(widget.cityId);
    if (city == null) return const Scaffold(body: SizedBox.shrink());
    final album = _album = state.albumOf(city);
    final count = album.pages.length + 2;
    if (_pages == null) {
      var start = 0;
      if (widget.stickers) {
        start = count - 1;
      } else if (album.pageOf(widget.routeId ?? '') case final p?) {
        start = p.number - 1;
      }
      _page = start;
      _pages = PageController(initialPage: start);
      _see(album, start);
    }
    String titleOf(int i) => i == 0
        ? 'Portada'
        : i == count - 1
        ? 'Pegatinas'
        : album.pages[i - 1].seal.entry.title;
    bool hasNews(int i) => i == 0
        ? false
        : i == count - 1
        ? album.newStickers > 0
        : album.pages[i - 1].news > 0;
    final name = album.city.city.name;
    final muted = context.inkSoft;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Cerrar el álbum',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'ÁLBUM DE ${name.toUpperCase()}',
                      overflow: TextOverflow.ellipsis,
                      style: monoLabel(weight: FontWeight.w700, color: context.ink),
                    ),
                  ),
                  Text(
                    '${_page + 1} / $count',
                    style: monoLabel(color: context.inkSoft),
                    semanticsLabel: 'Página ${_page + 1} de $count',
                  ),
                ],
              ),
            ),
            Expanded(
              child: Theme(
                // Lo de dentro está impreso en papel claro.
                data: buildLightTheme(),
                child: PageView.builder(
                  controller: _pages,
                  itemCount: count,
                  onPageChanged: (i) => setState(() {
                    _page = i;
                    _see(album, i);
                  }),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    child: i == 0
                        ? _CoverPage(album: album, muted: muted, onGo: _go)
                        : i == count - 1
                        ? _StickersPage(album: album)
                        : _RoutePage(album: album, page: album.pages[i - 1], onOpen: _openSlot),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Página anterior',
                    onPressed: _page > 0 ? () => _go(_page - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            titleOf(_page),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14, color: context.inkSoft),
                          ),
                        ),
                        if (hasNews(_page)) ...[
                          const SizedBox(width: 8),
                          const NewBadge(label: 'NUEVO', size: 9),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Página siguiente',
                    onPressed: _page < count - 1 ? () => _go(_page + 1) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La portada y, debajo, lo nuevo, con un acceso a cada página que lo tiene.
class _CoverPage extends StatelessWidget {
  const _CoverPage({required this.album, required this.muted, required this.onGo});

  final CityAlbum album;

  /// Color del texto fuera del papel (sigue el tema de la app).
  final Color muted;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final news = [
      for (final p in album.pages)
        if (p.news > 0) (p.number - 1, p.seal.entry.title, p.news),
      if (album.newStickers > 0) (album.pages.length + 1, 'Pegatinas', album.newStickers),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final reserve = news.isEmpty ? 30.0 : 128.0;
        final w = math.max(
          120.0,
          math.min(420.0, math.min(box.maxWidth, (box.maxHeight - reserve) * 0.72)),
        );
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: w,
                  child: AlbumCover(album: album),
                ),
                const SizedBox(height: 8),
                Text(
                  'Fotos reales de las rutas: créditos en Ajustes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
                if (news.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: w,
                    child: _NewsStrip(line: albumNewsLine(album), news: news, onGo: onGo),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// «Novedades»: lo nuevo y la página donde está.
class _NewsStrip extends StatelessWidget {
  const _NewsStrip({required this.line, required this.news, required this.onGo});

  final String line;
  final List<(int, String, int)> news;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AlbumColors.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AlbumColors.ink, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NewBadge(label: 'NOVEDADES', size: 10),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  line,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AlbumColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, (page, title, n)) in news.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Semantics(
                    button: true,
                    label: 'Ir a la página $title: $n ${n == 1 ? 'novedad' : 'novedades'}',
                    excludeSemantics: true,
                    child: Material(
                      color: AppColors.lila,
                      shape: const StadiumBorder(
                        side: BorderSide(color: AlbumColors.ink, width: 1.2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onGo(page),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          child: Text(
                            '$title · $n',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AlbumColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Una hoja del álbum: un fondo a sangre, el lomo a la izquierda y la onda
/// de color abajo; lo de encima se desplaza.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.background, required this.child});

  final Widget background;
  final Widget child;

  static const _radius = BorderRadius.horizontal(
    left: Radius.circular(4),
    right: Radius.circular(14),
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AlbumColors.paper,
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(child: background),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 20,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.2),
                      Colors.black.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            DefaultTextStyle.merge(
              style: const TextStyle(color: AlbumColors.ink),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 16, 44),
                child: child,
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(child: WavyEdge(height: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una etiqueta de papel pegada sobre el fondo, con su trozo de cinta.
class _Label extends StatelessWidget {
  const _Label({required this.child, this.tape = true});

  final Widget child;
  final bool tape;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            color: AlbumColors.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AlbumColors.ink, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 6,
                offset: const Offset(1.5, 3),
              ),
            ],
          ),
          child: child,
        ),
        if (tape) const Positioned(left: -10, top: -6, child: Tape(width: 46, angle: -0.6)),
      ],
    );
  }
}

class _TopicPill extends StatelessWidget {
  const _TopicPill({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AlbumColors.ink, width: 1.2),
    ),
    child: Text(
      label.toUpperCase(),
      style: monoLabel(size: 10.5, color: AlbumColors.ink, weight: FontWeight.w700),
    ),
  );
}

/// El fondo de la página de una ruta: el hecho para ella o su escena.
Widget _background(CityAlbum album, AlbumPage page) {
  final scene = CustomPaint(
    painter: PageScene(topic: page.seal.entry.topic.id, route: page.seal.content.key),
  );
  final made = album.backgroundOf(page);
  if (made == null) return scene;
  return Image.asset(made, fit: BoxFit.cover, errorBuilder: (_, _, _) => scene);
}

class _RoutePage extends StatelessWidget {
  const _RoutePage({required this.album, required this.page, required this.onOpen});

  final CityAlbum album;
  final AlbumPage page;
  final ValueChanged<AlbumSlot> onOpen;

  @override
  Widget build(BuildContext context) {
    final seal = page.seal;
    final entry = seal.entry;
    final topic = entry.topic;
    final photo = AppScope.of(context).photos[entry.cover];
    final shared = page.slots.any((s) => album.placeOf(s) != null);
    return _Sheet(
      background: _background(album, page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Label(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TopicPill(color: AppColors.tint(topic.color), label: topic.name),
                      const SizedBox(height: 8),
                      Semantics(
                        header: true,
                        child: Text(entry.title, style: posterStyle(30, color: AlbumColors.ink)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          '${page.slots.length} cromos',
                          '${page.colored} en color',
                          '${page.sketched} a lápiz',
                          if (page.news > 0) page.news == 1 ? '1 nuevo' : '${page.news} nuevos',
                        ].join(' · '),
                        style: const TextStyle(fontSize: 13, color: AlbumColors.inkSoft),
                      ),
                      if (photo != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Foto: ${photo.credit}',
                          style: monoLabel(size: 9.5, color: AlbumColors.inkSoft),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (photo != null) ...[
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _Polaroid(photo: photo, seed: page.number),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, box) {
              final cols = page.slots.length <= 4 ? 2 : 3;
              const gap = 16.0;
              final w = math.min(150.0, (box.maxWidth - gap * (cols - 1)) / cols);
              return Wrap(
                spacing: gap,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: [
                  for (final s in page.slots)
                    _SlotTile(slot: s, width: w, album: album, onOpen: onOpen),
                ],
              );
            },
          ),
          const SizedBox(height: 26),
          _Cheer(page: page),
          const SizedBox(height: 20),
          _Label(
            tape: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SealRow(page: page),
                const SizedBox(height: 12),
                const Text(
                  'En color: escuchado allí. A lápiz: escuchado desde otro sitio; '
                  'escúchalo en la parada y se pondrá en color.',
                  style: TextStyle(fontSize: 12.5, color: AlbumColors.inkSoft, height: 1.3),
                ),
                if (_specials(page) case final line?) ...[
                  const SizedBox(height: 8),
                  Text(
                    line,
                    style: const TextStyle(fontSize: 12.5, color: AlbumColors.inkSoft, height: 1.3),
                  ),
                ],
                if (shared) ...[
                  const SizedBox(height: 8),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StoriesBadge(count: 2, size: 11),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sitio con varias historias: sale en otras rutas, y en '
                          'cada una tiene su propio cromo.',
                          style: TextStyle(fontSize: 12.5, color: AlbumColors.inkSoft, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ],
                if (page.slots.any((s) => s.art != null) || album.backgroundOf(page) != null) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Las ilustraciones no son imágenes históricas.',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AlbumColors.inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// El sello de la ruta y cómo se consigue.
class _SealRow extends StatelessWidget {
  const _SealRow({required this.page});

  final AlbumPage page;

  @override
  Widget build(BuildContext context) {
    final seal = page.seal;
    final topic = seal.entry.topic;
    final p = seal.progress;
    final done = seal.completedAt;
    return Row(
      children: [
        SizedBox.square(
          dimension: 76,
          child: seal.complete
              ? Transform.rotate(
                  angle: -0.12,
                  child: RouteSealArt(topic: topic, heard: p.heard, total: p.total, complete: true),
                )
              : Opacity(
                  opacity: 0.55,
                  child: RouteSealArt(topic: topic, heard: p.heard, total: p.total),
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SELLO DE RUTA',
                style: monoLabel(size: 11, color: AlbumColors.ink, weight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                done != null
                    ? 'Estampado el ${longDate(done)}.'
                    : 'Se estampa al escuchar sus ${p.total} paradas. Llevas ${p.heard}.',
                style: const TextStyle(fontSize: 14, color: AlbumColors.ink),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Una foto real de la ruta, como una polaroid pegada con cinta.
class _Polaroid extends StatelessWidget {
  const _Polaroid({required this.photo, required this.seed});

  final Photo photo;
  final int seed;

  @override
  Widget build(BuildContext context) {
    const width = 96.0;
    return Semantics(
      image: true,
      label: 'Foto: ${photo.title}',
      child: Transform.rotate(
        angle: seed.isEven ? 0.07 : -0.07,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: width,
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(1.5, 3),
                  ),
                ],
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.asset(
                  photo.asset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const ColoredBox(color: AlbumColors.paperShade),
                ),
              ),
            ),
            const Positioned(top: -8, left: width / 2 - 22, child: Tape(width: 44, angle: 0.08)),
          ],
        ),
      ),
    );
  }
}

/// Ánimo al pie de la página, en una mancha lila.
class _Cheer extends StatelessWidget {
  const _Cheer({required this.page});

  final AlbumPage page;

  @override
  Widget build(BuildContext context) {
    final text = page.full
        ? '¡Página completa!'
        : page.pasted == page.slots.length
        ? '¡Ahora, ponla en color!'
        : page.pasted == 0
        ? '¡Estrena esta página!'
        : '¡Sigue completando tu álbum!';
    return Align(
      alignment: page.number.isEven ? Alignment.centerRight : Alignment.centerLeft,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 250),
            child: CustomPaint(
              painter: _Blob(seed: page.number),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(34, 20, 34, 22),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                    height: 1.05,
                    color: AlbumColors.ink,
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: -14,
            top: -16,
            width: 34,
            height: 34,
            child: CustomPaint(painter: Burst(color: AlbumColors.ink, angle: -2.3)),
          ),
        ],
      ),
    );
  }
}

class _Blob extends CustomPainter {
  const _Blob({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final path = blobPath(BlobKind.pebble, size, seed: seed);
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, Paint()..color = AppColors.lila);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AlbumColors.ink,
    );
  }

  @override
  bool shouldRepaint(_Blob old) => old.seed != seed;
}

/// Marca de los sitios con varias historias: un libro abierto y en cuántas
/// rutas sale.
class _StoriesBadge extends StatelessWidget {
  const _StoriesBadge({required this.count, this.size = 12});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: size * 0.45, vertical: size * 0.2),
    decoration: BoxDecoration(
      color: AlbumColors.sun,
      borderRadius: BorderRadius.circular(size),
      border: Border.all(color: AlbumColors.ink, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.2),
          blurRadius: 2,
          offset: const Offset(1, 1.5),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.auto_stories_rounded, size: size * 1.1, color: AlbumColors.ink),
        SizedBox(width: size * 0.25),
        Text(
          '$count',
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontWeight: FontWeight.w900,
            fontSize: size,
            height: 1.1,
            color: AlbumColors.ink,
          ),
        ),
      ],
    ),
  );
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.width,
    required this.album,
    required this.onOpen,
  });

  final AlbumSlot slot;
  final double width;
  final CityAlbum album;
  final ValueChanged<AlbumSlot> onOpen;

  @override
  Widget build(BuildContext context) {
    final place = album.placeOf(slot);
    final routes = place?.routesIn(album).length ?? 0;
    final small = width < 110;
    return Semantics(
      button: true,
      label: [cromoLabel(slot), if (place != null) 'este sitio sale en $routes rutas'].join('; '),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => showCromo(context, slot, album: album, onOpen: onOpen),
        child: SizedBox(
          width: width,
          height: width * 1.4,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CromoCard.of(slot, width: width),
              if (place != null)
                Positioned(
                  left: -6,
                  top: -8,
                  child: _StoriesBadge(count: routes, size: small ? 10 : 12),
                ),
              if (slot.isNew)
                Positioned(right: -8, top: -8, child: NewBadge(size: small ? 9.5 : 11)),
            ],
          ),
        ),
      ),
    );
  }
}

String _stateLine(AlbumSlot s) => switch (s.state) {
  CromoState.color => 'En color',
  CromoState.sketch => 'A lápiz',
  CromoState.missing => 'Sin conseguir',
};

/// Un cromo en grande, con lo que es, cómo se consigue y, si su sitio sale
/// en otras rutas, las otras historias que se cuentan allí. [onOpen] pasa a
/// otro cromo.
Future<void> showCromo(
  BuildContext context,
  AlbumSlot slot, {
  required CityAlbum album,
  ValueChanged<AlbumSlot>? onOpen,
}) {
  final route = slot.seal.entry;
  final at = slot.at;
  final place = album.placeOf(slot);
  final others = [
    for (final s in place?.slots ?? const <AlbumSlot>[])
      if (s.stop.id != slot.stop.id) s,
  ];
  return showModalBottomSheet<void>(
    // Desde el navegador, para que la hoja siga el tema de la app y no el
    // papel claro del álbum.
    context: Navigator.of(context).context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                FinishLight(
                  finish: slot.state == CromoState.color ? slot.finish : Finish.shine,
                  seed: slot.number,
                  builder: (_, light) => CromoCard.of(slot, width: 190, tilt: false, light: light),
                ),
                if (slot.isNew) const Positioned(right: -14, top: -8, child: NewBadge(size: 14)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'CROMO ${slot.number} · ${route.title.toUpperCase()}',
            style: monoLabel(color: sheet.inkSoft, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(slot.stop.title, style: Theme.of(sheet).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(switch (slot.state) {
            CromoState.color => 'En color: lo escuchaste allí el ${longDate(at!)}.',
            CromoState.sketch =>
              'A lápiz: lo escuchaste el ${longDate(at!)}, pero no desde la parada. '
                  'Escúchalo allí y se pondrá en color.',
            CromoState.missing =>
              'Escucha esta parada de «${route.title}» para conseguirlo. Si la '
                  'escuchas allí, el cromo será en color.',
          }, style: const TextStyle(fontSize: 16)),
          if (slot.finish.special) ...[
            const SizedBox(height: 8),
            _FinishNote(
              finish: slot.finish,
              text: slot.state == CromoState.color
                  ? 'Es un cromo ${slot.finish.label}. Pasa el dedo por encima para verle el brillo.'
                  : 'En color será un cromo ${slot.finish.label}: escúchalo en la parada.',
            ),
          ],
          const SizedBox(height: 8),
          Text(switch (slot.art) {
            final art? when art.made.isNotEmpty =>
              'Ilustración hecha con ${art.made}: no es una imagen histórica.',
            _? => 'Ilustración: no es una imagen histórica.',
            null => 'Aún sin ilustración: de momento lleva el dibujo de su sello.',
          }, style: TextStyle(fontSize: 14, color: sheet.inkSoft)),
          if (place != null) ...[
            const SizedBox(height: 22),
            Text(
              'OTRAS HISTORIAS DE ESTE SITIO',
              style: monoLabel(color: sheet.inkSoft, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${place.name} sale en ${place.routesIn(album).length} rutas, y cada '
              'historia que se cuenta allí es otro cromo. Junta los '
              '${place.slots.length} y ganas su pegatina.',
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (final o in others)
              _OtherStory(
                slot: o,
                onTap: onOpen == null
                    ? null
                    : () {
                        Navigator.pop(sheet);
                        onOpen(o);
                      },
              ),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(sheet);
              openRoute(context, route);
            },
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Ver la ruta'),
          ),
        ],
      ),
    ),
  );
}

/// Otro cromo del mismo sitio, en pequeño, con su ruta.
class _OtherStory extends StatelessWidget {
  const _OtherStory({required this.slot, this.onTap});

  final AlbumSlot slot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final route = slot.seal.entry.title;
    return Semantics(
      button: onTap != null,
      label:
          'Cromo ${slot.number}, ${slot.stop.title}, de «$route»: ${_stateLine(slot).toLowerCase()}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              CromoCard.of(slot, width: 50, tilt: false),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route.toUpperCase(),
                      style: monoLabel(size: 11, color: context.inkSoft, weight: FontWeight.w700),
                    ),
                    Text(
                      slot.stop.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(_stateLine(slot), style: TextStyle(fontSize: 13, color: context.inkSoft)),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.arrow_forward, color: context.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _StickersPage extends StatelessWidget {
  const _StickersPage({required this.album});

  final CityAlbum album;

  @override
  Widget build(BuildContext context) {
    final places = [
      for (final s in album.stickers)
        if (s.place != null) s,
    ];
    final topics = [
      for (final s in album.stickers)
        if (s.topic != null) s,
    ];
    final levels = [
      for (final s in album.stickers)
        if (s.level != null) s,
    ];
    return _Sheet(
      background: ColoredBox(
        color: AlbumColors.backing,
        child: CustomPaint(
          painter: PageScene(topic: '', route: 'pegatinas'),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Label(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('PEGATINAS', style: posterStyle(30, color: AlbumColors.ink)),
                ),
                const SizedBox(height: 4),
                Text(
                  'Se ganan juntando las historias de un mismo sitio, completando '
                  'rutas de cada temática y subiendo de nivel. '
                  '${album.earnedStickers} de ${album.stickers.length}.',
                  style: const TextStyle(fontSize: 13.5, color: AlbumColors.inkSoft, height: 1.3),
                ),
              ],
            ),
          ),
          if (places.isNotEmpty)
            _StickerSection(
              title: 'De sitios con varias historias',
              line:
                  'Sitios por los que pasan varias rutas, cada una con su '
                  'historia: junta todos sus cromos.',
              stickers: places,
              album: album,
              titleLines: 3,
            ),
          _StickerSection(
            title: 'De temáticas',
            line: 'Completa una ruta de la temática.',
            stickers: topics,
            album: album,
          ),
          _StickerSection(
            title: 'De nivel',
            line: 'Una por cada nivel que alcances.',
            stickers: levels,
            album: album,
          ),
        ],
      ),
    );
  }
}

class _StickerSection extends StatelessWidget {
  const _StickerSection({
    required this.title,
    required this.line,
    required this.stickers,
    required this.album,
    this.titleLines = 2,
  });

  final String title;
  final String line;
  final List<AlbumSticker> stickers;
  final CityAlbum album;
  final int titleLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: _Label(
        tape: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: posterStyle(21, color: AlbumColors.ink)),
            ),
            const SizedBox(height: 2),
            Text(
              '$line ${stickers.where((s) => s.earned).length} de ${stickers.length}.',
              style: const TextStyle(fontSize: 12.5, color: AlbumColors.inkSoft, height: 1.3),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - 2 * 10) / 3;
                return Wrap(
                  spacing: 10,
                  runSpacing: 18,
                  children: [
                    for (final s in stickers)
                      Semantics(
                        button: true,
                        label:
                            'Pegatina ${s.title}: ${s.earned ? 'conseguida' : s.how}'
                            '${s.isNew ? ', nueva' : ''}',
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => _showSticker(context, s, album),
                          child: SizedBox(
                            width: w,
                            child: Column(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    StickerArt(sticker: s, size: math.min(84, w - 12)),
                                    if (s.isNew)
                                      const Positioned(
                                        right: -12,
                                        top: -6,
                                        child: NewBadge(label: 'NUEVA', size: 9.5),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.title,
                                  maxLines: titleLines,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                    color: s.earned ? AlbumColors.ink : AlbumColors.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showSticker(BuildContext context, AlbumSticker s, CityAlbum album) {
  final place = s.place;
  return showModalBottomSheet<void>(
    context: Navigator.of(context).context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: FinishLight(
              finish: s.earned ? s.finish : Finish.shine,
              seed: stableHash(s.id),
              builder: (_, light) => StickerArt(sticker: s, size: 140, light: light),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            place != null
                ? 'PEGATINA DE SITIO'
                : s.topic != null
                ? 'PEGATINA DE TEMÁTICA'
                : 'PEGATINA DE NIVEL',
            style: monoLabel(color: sheet.inkSoft, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(s.title, style: Theme.of(sheet).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(s.earned ? 'Ya la tienes. ${s.how}' : s.how, style: const TextStyle(fontSize: 16)),
          if (s.finish.special) ...[
            const SizedBox(height: 8),
            _FinishNote(
              finish: s.finish,
              text: s.earned
                  ? 'Es una pegatina ${_feminine(s.finish)}. Pasa el dedo por encima para verle el brillo.'
                  : 'Será una pegatina ${_feminine(s.finish)}.',
            ),
          ],
          if (place != null) ...[
            const SizedBox(height: 16),
            Text(
              'SUS CROMOS, UNO POR HISTORIA',
              style: monoLabel(color: sheet.inkSoft, weight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final slot in place.slots)
                  Semantics(
                    label: cromoLabel(slot),
                    excludeSemantics: true,
                    child: CromoCard.of(slot, width: 64, tilt: false),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// La portada del álbum: papel crema, el sol, el nombre de la ciudad
/// subrayado a rotulador y un collage de fotos reales de sus rutas
/// recortadas con borde blanco.
class AlbumCover extends StatelessWidget {
  const AlbumCover({super.key, required this.album, this.compact = false});

  final CityAlbum album;

  /// Pequeña, en la estantería del Pasaporte: sin el lema ni la etiqueta.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = album.city.city.name;
    final photos = cityPhotos(AppScope.of(context), album.city.city).take(4).toList();
    const radius = BorderRadius.horizontal(left: Radius.circular(4), right: Radius.circular(12));
    return Semantics(
      image: true,
      label: 'Portada del álbum de cromos de $name',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 0.72,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: AlbumColors.paper,
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(2, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: PaperTexture(seed: stableHash(name))),
                    Positioned(
                      right: -w * 0.12,
                      top: -w * 0.14,
                      child: _Disc(size: w * 0.5, color: AlbumColors.sun),
                    ),
                    Positioned(
                      right: w * 0.33,
                      top: w * 0.05,
                      width: w * 0.13,
                      height: w * 0.13,
                      child: const CustomPaint(painter: Burst(angle: -0.9)),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: h * 0.42,
                      bottom: h * 0.07,
                      child: _Collage(photos: photos),
                    ),
                    Positioned(
                      left: w * 0.03,
                      top: h * 0.4,
                      width: w * 0.12,
                      height: w * 0.12,
                      child: const CustomPaint(painter: Burst(angle: -2.4)),
                    ),
                    // Lomo.
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: w * 0.06,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.16),
                              Colors.black.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(w * 0.1, w * 0.1, w * 0.08, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Álbum de cromos',
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontWeight: FontWeight.w800,
                              fontSize: w * 0.075,
                              height: 1,
                              color: AlbumColors.ink,
                            ),
                          ),
                          SizedBox(
                            width: w * 0.8,
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 0,
                                  right: w * 0.04,
                                  bottom: 0,
                                  height: w * 0.075,
                                  child: const CustomPaint(painter: Swash()),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    name.toUpperCase(),
                                    style: posterStyle(
                                      w * 0.25,
                                      color: AlbumColors.ink,
                                    ).copyWith(height: 1.05),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!compact) ...[
                            SizedBox(height: w * 0.025),
                            Text(
                              'Colecciona la ciudad, vive la ruta',
                              style: TextStyle(
                                fontSize: w * 0.046,
                                fontWeight: FontWeight.w600,
                                color: AlbumColors.ink,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Positioned(left: 0, right: 0, bottom: 0, child: WavyEdge(height: w * 0.085)),
                    if (!compact)
                      Positioned(
                        left: w * 0.09,
                        bottom: w * 0.05,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: w * 0.035, vertical: w * 0.014),
                          decoration: BoxDecoration(
                            color: AlbumColors.pill,
                            borderRadius: BorderRadius.circular(w),
                            border: Border.all(color: AlbumColors.ink, width: 1.4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.place_rounded, size: w * 0.05, color: AlbumColors.ink),
                              SizedBox(width: w * 0.01),
                              Text(
                                name,
                                style: TextStyle(
                                  fontFamily: AppFonts.display,
                                  fontWeight: FontWeight.w800,
                                  fontSize: w * 0.045,
                                  color: AlbumColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Brillo del cartón plastificado.
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.25),
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0),
                              Colors.black.withValues(alpha: 0.06),
                            ],
                            stops: const [0, 0.3, 0.75, 1],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Fotos de las rutas recortadas como pegatinas troqueladas, solapadas.
class _Collage extends StatelessWidget {
  const _Collage({required this.photos});

  final List<(RouteEntry, Photo)> photos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        // Sitio, tamaño, forma y giro de cada recorte.
        final spots = [
          (Offset(w * 0.05, 0), w * 0.5, BlobKind.flower, -0.06),
          (Offset(w * 0.55, w * 0.03), w * 0.4, BlobKind.pebble, 0.08),
          (Offset(w * 0.3, w * 0.33), w * 0.36, BlobKind.squircle, 0.05),
          (Offset(w * 0.7, w * 0.42), w * 0.25, BlobKind.pebble, -0.1),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (_, photo)) in photos.take(spots.length).indexed)
              Positioned(
                left: spots[i].$1.dx,
                top: spots[i].$1.dy,
                child: _CutOut(
                  photo: photo,
                  size: spots[i].$2,
                  kind: spots[i].$3,
                  angle: spots[i].$4,
                  seed: i * 2 + 1,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CutOut extends StatelessWidget {
  const _CutOut({
    required this.photo,
    required this.size,
    required this.kind,
    required this.angle,
    required this.seed,
  });

  final Photo photo;
  final double size;
  final BlobKind kind;
  final double angle;
  final int seed;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _DieCut(kind: kind, seed: seed),
          ),
          Padding(
            padding: EdgeInsets.all(size * 0.045),
            child: ClipPath(
              clipper: BlobClipper(kind, seed: seed),
              child: Image.asset(
                photo.asset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(color: AlbumColors.paperShade),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// El borde blanco del troquel, con su sombra.
class _DieCut extends CustomPainter {
  const _DieCut({required this.kind, required this.seed});

  final BlobKind kind;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final path = blobPath(kind, size, seed: seed);
    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_DieCut old) => old.kind != kind || old.seed != seed;
}

class _Disc extends StatelessWidget {
  const _Disc({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

/// «holográfica», «dorada»: el acabado dicho de una pegatina.
String _feminine(Finish f) => switch (f) {
  Finish.silver => 'plateada',
  Finish.gold => 'dorada',
  Finish.holo => 'holográfica',
  _ => f.label,
};

/// Una línea sobre el acabado, con una muestra de su lámina.
class _FinishNote extends StatelessWidget {
  const _FinishNote({required this.finish, required this.text});

  final Finish finish;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.only(top: 1, right: 10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          gradient: finishEdge(finish, 0.3),
          border: Border.all(color: context.ink, width: 1.2),
        ),
        child: finish == Finish.glitter
            ? const Icon(Icons.auto_awesome, size: 13, color: AlbumColors.ink)
            : null,
      ),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
    ],
  );
}

/// Los cromos especiales de una página, en una frase: «Hay un cromo dorado y
/// uno holográfico: el acabado se ve en color.»
String? _specials(AlbumPage page) {
  final finishes = [
    for (final s in page.slots)
      if (s.finish.special) s.finish,
  ];
  if (finishes.isEmpty) return null;
  final names = [for (final f in finishes) f.label];
  final list = names.length == 1
      ? 'un cromo ${names.first}'
      : 'un cromo ${names.first}${[for (final n in names.sublist(1, names.length - 1)) ', uno $n'].join()} y uno ${names.last}';
  return 'Hay $list: el acabado se ve cuando está en color.';
}
