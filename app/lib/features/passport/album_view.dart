import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/album.dart';
import '../../core/app_state.dart';
import '../../core/ui/cromo.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/route_seal.dart';
import '../../core/ui/theme.dart';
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

/// El álbum de cromos de una ciudad, página a página, como uno de papel:
/// portada, una página por ruta con un hueco por parada y su sello, y al
/// final las pegatinas. El papel es papel también en el modo oscuro.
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

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  void _go(int to) => Motion.reduced(context)
      ? _pages!.jumpToPage(to)
      : _pages!.animateToPage(
          to,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final city = state.collection().cityOf(widget.cityId);
    if (city == null) return const Scaffold(body: SizedBox.shrink());
    final album = state.albumOf(city);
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
    }
    String titleOf(int i) => i == 0
        ? 'Portada'
        : i == count - 1
        ? 'Pegatinas'
        : album.pages[i - 1].seal.entry.title;
    final name = album.city.city.name;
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
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: i == 0
                        ? Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: AlbumCover(album: album),
                            ),
                          )
                        : i == count - 1
                        ? _Paper(
                            seed: i,
                            child: _StickersPage(album: album),
                          )
                        : _Paper(
                            seed: i,
                            child: _RoutePage(album: album, page: album.pages[i - 1]),
                          ),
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
                    child: Text(
                      titleOf(_page),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: context.inkSoft),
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

/// Una hoja de papel de álbum: crema, con fibras, sombra y el lomo a la
/// izquierda.
class _Paper extends StatelessWidget {
  const _Paper({required this.child, this.seed = 7});

  final Widget child;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AlbumColors.paper,
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(4),
          right: Radius.circular(10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(4),
          right: Radius.circular(10),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: PaperTexture(seed: seed)),
            // Sombra del lomo.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            DefaultTextStyle.merge(
              style: const TextStyle(color: AlbumColors.ink),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(26, 18, 18, 22),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cabecera impresa de cada página.
class _RunningHead extends StatelessWidget {
  const _RunningHead({required this.left, required this.right});

  final String left;
  final String right;

  @override
  Widget build(BuildContext context) {
    final style = monoLabel(size: 10, color: AlbumColors.inkSoft);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(left, style: style, overflow: TextOverflow.ellipsis),
            ),
            Text(right, style: style),
          ],
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: AlbumColors.inkSoft.withValues(alpha: 0.35)),
      ],
    );
  }
}

class _RoutePage extends StatelessWidget {
  const _RoutePage({required this.album, required this.page});

  final CityAlbum album;
  final AlbumPage page;

  @override
  Widget build(BuildContext context) {
    final seal = page.seal;
    final topic = seal.entry.topic;
    final p = seal.progress;
    final done = seal.completedAt;
    final city = album.city.city.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RunningHead(left: 'ÁLBUM DE ${city.toUpperCase()}', right: 'PÁG. ${page.number}'),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.tint(topic.color),
                shape: BoxShape.circle,
                border: Border.all(color: AlbumColors.ink),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              topic.name.toUpperCase(),
              style: monoLabel(size: 11, color: AlbumColors.ink, weight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(seal.entry.title, style: posterStyle(32, color: AlbumColors.ink)),
        ),
        const SizedBox(height: 4),
        Text(
          '${page.slots.length} cromos · ${page.colored} en color · ${page.sketched} a lápiz',
          style: const TextStyle(fontSize: 13, color: AlbumColors.inkSoft),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, box) {
            final cols = page.slots.length <= 4 ? 2 : 3;
            const gap = 14.0;
            final w = math.min(150.0, (box.maxWidth - gap * (cols - 1)) / cols);
            return Wrap(
              spacing: gap,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [for (final s in page.slots) _SlotTile(slot: s, width: w, city: city)],
            );
          },
        ),
        const SizedBox(height: 22),
        Container(height: 1, color: AlbumColors.inkSoft.withValues(alpha: 0.35)),
        const SizedBox(height: 14),
        Row(
          children: [
            SizedBox.square(
              dimension: 84,
              child: seal.complete
                  ? Transform.rotate(
                      angle: -0.12,
                      child: RouteSealArt(
                        topic: topic,
                        heard: p.heard,
                        total: p.total,
                        complete: true,
                      ),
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
                        : 'Se estampa al escuchar sus ${p.total} paradas. '
                              'Llevas ${p.heard}.',
                    style: const TextStyle(fontSize: 14, color: AlbumColors.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'En color: escuchado allí. A lápiz: escuchado desde otro sitio; '
          'escúchalo en la parada y se pondrá en color.',
          style: TextStyle(fontSize: 12.5, color: AlbumColors.inkSoft, height: 1.3),
        ),
        if (page.slots.any((s) => s.art != null)) ...[
          const SizedBox(height: 6),
          const Text(
            'Las ilustraciones no son imágenes históricas.',
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AlbumColors.inkSoft),
          ),
        ],
      ],
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.slot, required this.width, required this.city});

  final AlbumSlot slot;
  final double width;
  final String city;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: cromoLabel(slot),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => showCromo(context, slot, city: city),
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              CromoCard.of(slot, width: width),
              const SizedBox(height: 8),
              Text(
                '${slot.number}. ${slot.stop.title}',
                maxLines: 3,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, height: 1.2, color: AlbumColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un cromo en grande, con lo que es y cómo se consigue.
Future<void> showCromo(BuildContext context, AlbumSlot slot, {required String city}) {
  final route = slot.seal.entry;
  final at = slot.at;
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
          Center(child: CromoCard.of(slot, width: 190, tilt: false)),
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
          const SizedBox(height: 8),
          Text(switch (slot.art) {
            final art? when art.made.isNotEmpty =>
              'Ilustración hecha con ${art.made}: no es una imagen histórica.',
            _? => 'Ilustración: no es una imagen histórica.',
            null => 'Aún sin ilustración: de momento lleva el dibujo de su sello.',
          }, style: TextStyle(fontSize: 14, color: sheet.inkSoft)),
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

class _StickersPage extends StatelessWidget {
  const _StickersPage({required this.album});

  final CityAlbum album;

  @override
  Widget build(BuildContext context) {
    final city = album.city.city.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RunningHead(
          left: 'ÁLBUM DE ${city.toUpperCase()}',
          right: 'PÁG. ${album.pages.length + 2}',
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text('PEGATINAS', style: posterStyle(32, color: AlbumColors.ink)),
        ),
        const SizedBox(height: 4),
        Text(
          'No hace falta ir a ningún sitio: se ganan completando rutas de cada '
          'temática y subiendo de nivel. ${album.earnedStickers} de ${album.stickers.length}.',
          style: const TextStyle(fontSize: 13.5, color: AlbumColors.inkSoft, height: 1.3),
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AlbumColors.backing,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AlbumColors.inkSoft.withValues(alpha: 0.25)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
            child: LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - 2 * 10) / 3;
                return Wrap(
                  spacing: 10,
                  runSpacing: 18,
                  children: [
                    for (final s in album.stickers)
                      Semantics(
                        button: true,
                        label: 'Pegatina ${s.title}: ${s.earned ? 'conseguida' : s.how}',
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => _showSticker(context, s),
                          child: SizedBox(
                            width: w,
                            child: Column(
                              children: [
                                StickerArt(sticker: s, size: math.min(84, w - 12)),
                                const SizedBox(height: 6),
                                Text(
                                  s.title,
                                  maxLines: 2,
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
          ),
        ),
      ],
    );
  }
}

Future<void> _showSticker(BuildContext context, AlbumSticker s) => showModalBottomSheet<void>(
  context: Navigator.of(context).context,
  useSafeArea: true,
  builder: (sheet) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(child: StickerArt(sticker: s, size: 140)),
        const SizedBox(height: 16),
        Text(
          s.topic != null ? 'PEGATINA DE TEMÁTICA' : 'PEGATINA DE NIVEL',
          style: monoLabel(color: sheet.inkSoft, weight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(s.title, style: Theme.of(sheet).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(s.earned ? 'Ya la tienes. ${s.how}' : s.how, style: const TextStyle(fontSize: 16)),
      ],
    ),
  ),
);

/// La portada del álbum: cartón brillante, el nombre de la ciudad, tres
/// cromos de muestra y la etiqueta «Este álbum es de».
class AlbumCover extends StatelessWidget {
  const AlbumCover({super.key, required this.album, this.compact = false});

  final CityAlbum album;

  /// Pequeña, en la pestaña Pasaporte: sin la etiqueta de abajo.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = album.city.city.name;
    final sample = album.slots.take(3).toList();
    return AspectRatio(
      aspectRatio: 0.72,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: AlbumColors.cover,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(4),
                right: Radius.circular(12),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(2, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(4),
                right: Radius.circular(12),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Círculos impresos de fondo.
                  Positioned(
                    right: -w * 0.25,
                    top: -w * 0.2,
                    child: _Disc(size: w * 0.9, color: AppColors.amarillo.withValues(alpha: 0.9)),
                  ),
                  Positioned(
                    left: -w * 0.2,
                    bottom: -w * 0.25,
                    child: _Disc(size: w * 0.8, color: AppColors.lila.withValues(alpha: 0.9)),
                  ),
                  // Lomo.
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: w * 0.07,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AlbumColors.coverDeep,
                            AlbumColors.coverDeep.withValues(alpha: 0.6),
                            Colors.white.withValues(alpha: 0.25),
                          ],
                          stops: const [0, 0.7, 1],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(w * 0.13, w * 0.07, w * 0.07, w * 0.06),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ÁLBUM DE CROMOS',
                          style: monoLabel(
                            size: math.max(9, w * 0.04),
                            color: AlbumColors.ink,
                            weight: FontWeight.w700,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            name.toUpperCase(),
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontWeight: FontWeight.w900,
                              fontSize: w * 0.22,
                              height: 1,
                              color: Colors.white,
                              shadows: const [
                                Shadow(color: AlbumColors.ink, offset: Offset(2.5, 2.5)),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          '${album.total} cromos · ${album.stickers.length} pegatinas',
                          style: TextStyle(
                            fontSize: math.max(9, w * 0.042),
                            fontWeight: FontWeight.w700,
                            color: AlbumColors.ink,
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: SizedBox(
                              width: w * 0.75,
                              height: w * 0.5,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  for (final (i, s) in sample.indexed)
                                    Transform.translate(
                                      offset: Offset((i - 1) * w * 0.19, (i - 1).abs() * w * 0.03),
                                      child: Transform.rotate(
                                        angle: (i - 1) * 0.2,
                                        child: CromoCard(
                                          number: s.number,
                                          title: s.stop.title,
                                          topic: s.topic,
                                          state: CromoState.color,
                                          art: s.art?.asset,
                                          width: w * 0.3,
                                          tilt: false,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (!compact)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(horizontal: w * 0.04, vertical: w * 0.03),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AlbumColors.ink, width: 1.2),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'ESTE ÁLBUM ES DE',
                                  style: monoLabel(
                                    size: math.max(8, w * 0.032),
                                    color: AlbumColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    height: 1,
                                    margin: const EdgeInsets.only(top: 10),
                                    color: AlbumColors.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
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
                            Colors.white.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(alpha: 0),
                            Colors.black.withValues(alpha: 0.08),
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
    );
  }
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
