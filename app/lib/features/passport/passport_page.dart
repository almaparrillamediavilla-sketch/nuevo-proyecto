import 'package:material_ui/material_ui.dart';

import '../../core/album.dart';
import '../../core/app_state.dart';
import '../../core/collection.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/route_seal.dart';
import '../../core/ui/theme.dart';
import '../explore/explore_page.dart';
import '../settings/settings_page.dart';
import 'album_view.dart';

const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// «3 de mayo de 2026».
String longDate(DateTime d) => '${d.day} de ${_months[d.month - 1]} de ${d.year}';

/// «Te falta 1 sello» / «Te faltan 4 sellos».
String _missing(int n, String one, String many) =>
    n == 1 ? 'Te falta 1 $one' : 'Te faltan $n $many';

/// Pasaporte: una colección que se llena paseando. Arriba, el nivel en la
/// ciudad elegida; debajo, lo que está más cerca de completarse y, por
/// ciudad, su álbum de cromos (una página por ruta, un cromo por parada y su
/// sello de ruta) con el índice de sus páginas. Todo sale de las paradas
/// escuchadas y de los cromos en color guardados en el móvil
/// (docs/product/gamification.md).
class PassportPage extends StatelessWidget {
  const PassportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final c = state.collection();
    final closest = c.closest;
    // La ciudad elegida primero; después, las demás por sellos.
    final pages = [...c.cities]
      ..sort((a, b) {
        final chosen = state.city?.id;
        if (a.city.id == chosen) return -1;
        if (b.city.id == chosen) return 1;
        return b.stamps.compareTo(a.stamps);
      });
    final top = pages.firstOrNull;
    final albums = {for (final city in pages) city.city.id: state.albumOf(city)};
    int sum(int Function(CityAlbum a) f) => albums.values.fold(0, (n, a) => n + f(a));
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('pasaporte', style: text.displayMedium),
                ),
              ),
              const SettingsButton(),
            ],
          ),
          const SizedBox(height: 14),
          if (top != null) ...[_LevelCard(city: top), const SizedBox(height: 10)],
          _Stats(
            stats: [
              ('${sum((a) => a.pasted)}', 'de ${sum((a) => a.total)} cromos'),
              ('${sum((a) => a.colored)}', 'en color'),
              ('${c.completeRoutes}', 'de ${c.seals.length} sellos de ruta'),
              ('${sum((a) => a.earnedStickers)}', 'de ${sum((a) => a.stickers.length)} pegatinas'),
              if (c.cities.length > 1) ('${c.visitedCities}', 'de ${c.cities.length} ciudades'),
            ],
          ),
          if (closest != null) ...[
            const SizedBox(height: 14),
            _Closest(seal: closest),
          ] else if (c.stamps == 0) ...[
            const SizedBox(height: 14),
            const _FirstStamp(),
          ],
          for (final city in pages) ...[
            const SizedBox(height: 28),
            _CityHeader(city: city, showLevel: city != top),
            const SizedBox(height: 14),
            _AlbumCard(album: albums[city.city.id]!),
            const SizedBox(height: 18),
            Text(
              'PÁGINAS DEL ÁLBUM',
              style: monoLabel(color: context.inkSoft, weight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.66,
              children: [for (final s in city.seals) _SealTile(seal: s)],
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'El álbum se guarda solo en este móvil. Sin sobres ni repetidos: '
            'cada cromo sale de escuchar su parada. Sin rankings ni rachas: nada '
            'se pierde por no salir un día.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: context.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// El nivel en una ciudad: emblema, nombre, lo que falta para el siguiente y
/// la escalera de los seis. Al tocarla, cómo se sube.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.city});

  final CityCollection city;

  @override
  Widget build(BuildContext context) {
    final c = city;
    final level = c.level;
    final next = c.nextLevel;
    final (_, color) = levelLook(level);
    final name = c.city.name;
    final status = switch (next) {
      final next? => '${_missing(c.toNext, 'parada', 'paradas')} para ${next.name}.',
      null when c.open == 0 => 'Todas las rutas de $name, con su sello.',
      null =>
        c.open == 1
            ? 'Queda 1 ruta sin sello en $name.'
            : 'Quedan ${c.open} rutas sin sello en $name.',
    };
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;
    final statusText = Text(
      status,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );
    return Semantics(
      button: true,
      label:
          'Nivel en $name, ${level.rank + 1} de ${passportLevels.length}: ${level.name}. $status',
      hint: 'Ver cómo se sube de nivel',
      excludeSemantics: true,
      child: Material(
        color: context.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: context.ink, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showLevels(context, c),
          child: Stack(
            children: [
              // Un toque del color del nivel, como una esquina de papel.
              Positioned(
                right: -40,
                top: -40,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        StampIn(
                          delay: const Duration(milliseconds: 150),
                          child: LevelEmblem(level: level, size: 88),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${name.toUpperCase()} · NIVEL ${level.rank + 1} DE '
                                '${passportLevels.length}',
                                style: monoLabel(color: context.inkSoft, weight: FontWeight.w700),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(level.name.toUpperCase(), style: posterStyle(46)),
                              ),
                              Text(level.line, style: const TextStyle(fontSize: 15)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PopProgress(
                      value: next == null ? 1 : c.heard - c.levelFloor,
                      total: next == null ? 1 : c.steps[next.rank] - c.levelFloor,
                      fill: color,
                    ),
                    const SizedBox(height: 8),
                    // Con el texto grande, la escalera va debajo de la frase.
                    Flex(
                      direction: big ? Axis.vertical : Axis.horizontal,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (big) statusText else Expanded(child: statusText),
                        if (big) const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final l in passportLevels)
                              Padding(
                                padding: const EdgeInsets.only(left: 3),
                                child: LevelEmblem(
                                  level: l,
                                  size: 24,
                                  reached: l.rank <= level.rank,
                                ),
                              ),
                          ],
                        ),
                      ],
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

/// Cómo se sube: los seis niveles de la ciudad, con lo que pide cada uno
/// hoy, y lo que cuenta cada colección.
void _showLevels(BuildContext context, CityCollection c) {
  final steps = c.steps;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Cómo se sube de nivel', style: Theme.of(sheet).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Cada parada que escuchas entera es un cromo para tu álbum. Cada '
            'ciudad tiene sus seis niveles, que se miden con la parte de sus '
            'paradas que has escuchado: cuando llegan rutas nuevas, lo que pide '
            'cada nivel se ajusta solo. Lo conseguido no se pierde nunca.',
            style: TextStyle(fontSize: 15, color: sheet.inkSoft),
          ),
          const SizedBox(height: 14),
          for (final l in passportLevels)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  LevelEmblem(level: l, size: 44, reached: l.rank <= c.level.rank),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.rank == 0 ? l.name : '${l.name} · ${l.rule}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          l.rank < 2
                              ? l.line
                              : 'Hoy, ${steps[l.rank]} paradas en ${c.city.name}. ${l.line}',
                          style: TextStyle(fontSize: 14, color: sheet.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  if (l.rank == c.level.rank) Icon(Icons.arrow_back, color: sheet.ink, size: 20),
                ],
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            'Cromos: en color si escuchas la parada allí (el móvil detecta que '
            'has llegado; solo se guarda la fecha, nunca dónde estabas). Si la '
            'escuchas desde otro sitio, a lápiz, y se pone en color cuando la '
            'escuches allí.',
            style: TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sello de ruta: al escuchar todas las paradas de una ruta. Las '
            'opcionales dan su cromo, pero no hacen falta para el sello ni '
            'cuentan para el nivel.',
            style: TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pegatinas: una por temática, al completar una de sus rutas, y una '
            'por nivel.',
            style: TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            'Sin rankings, sin rachas y sin premios: es tu colección, a tu ritmo.',
            style: TextStyle(fontSize: 15, color: sheet.inkSoft),
          ),
        ],
      ),
    ),
  );
}

/// Las tres cifras, en fila; con el texto grande, una debajo de otra para
/// que no se partan las palabras.
class _Stats extends StatelessWidget {
  const _Stats({required this.stats});

  final List<(String, String)> stats;

  @override
  Widget build(BuildContext context) {
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;
    if (big) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (value, label)) in stats.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            _Stat(value: value, label: label),
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (value, label)) in stats.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _Stat(value: value, label: label),
            ),
          ],
        ],
      ),
    );
  }
}

/// Un número grande y lo que cuenta.
class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(22)),
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: posterStyle(36)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 13, color: context.inkSoft)),
          ],
        ),
      ),
    );
  }
}

/// «Casi lo tienes»: la ruta empezada a la que menos le falta.
class _Closest extends StatelessWidget {
  const _Closest({required this.seal});

  final RouteSeal seal;

  @override
  Widget build(BuildContext context) {
    final next = seal.progress.next;
    return Material(
      color: AppColors.tint(seal.entry.topic.color),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openRoute(context, seal.entry),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.tinta, width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.approval_outlined, color: AppColors.tinta),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CASI LO TIENES',
                      style: monoLabel(color: AppColors.tinta, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_missing(seal.missing, 'parada', 'paradas')} para el sello de '
                      '«${seal.entry.title}»',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.tinta,
                      ),
                    ),
                    if (next != null)
                      Text(
                        'La siguiente: ${next.title}',
                        style: const TextStyle(fontSize: 14, color: AppColors.tinta),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, color: AppColors.tinta),
            ],
          ),
        ),
      ),
    );
  }
}

/// Antes del primer cromo.
class _FirstStamp extends StatelessWidget {
  const _FirstStamp();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.ink, width: 1.5),
      ),
      child: Text(
        'Tu primer cromo llega al escuchar una parada entera de cualquier ruta; '
        'si la escuchas allí, en color. Con él subes a ${passportLevels[1].name}.',
        style: const TextStyle(fontSize: 15),
      ),
    );
  }
}

/// Nombre de la ciudad, sus sellos de ruta y sus cromos; con
/// [showLevel], también su nivel (el de la ciudad de arriba ya se ve).
class _CityHeader extends StatelessWidget {
  const _CityHeader({required this.city, this.showLevel = false});

  final CityCollection city;
  final bool showLevel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(city.city.name.toUpperCase(), style: posterStyle(40)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${city.complete}/${city.seals.length} RUTAS',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        const SizedBox(height: 8),
        PopProgress(value: city.complete, total: city.seals.length),
        const SizedBox(height: 6),
        Text(
          '${city.stamps} de ${city.total} cromos',
          style: TextStyle(fontSize: 13, color: context.inkSoft),
        ),
        if (showLevel) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              LevelEmblem(level: city.level, size: 28),
              const SizedBox(width: 8),
              Text(
                'NIVEL: ${city.level.name.toUpperCase()}',
                style: monoLabel(weight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Una página del índice del álbum: el sello de una ruta, conseguido o en
/// hueco. Abre el álbum por esa página.
class _SealTile extends StatelessWidget {
  const _SealTile({required this.seal});

  final RouteSeal seal;

  @override
  Widget build(BuildContext context) {
    final p = seal.progress;
    final status = seal.complete
        ? 'completa'
        : p.heard == 0
        ? 'sin empezar'
        : '${p.heard} de ${p.total} paradas';
    final done = seal.completedAt;
    return Semantics(
      button: true,
      label: done != null
          ? 'Sello de la ruta ${seal.entry.title}, conseguido el ${longDate(done)}'
          : 'Sello de la ruta ${seal.entry.title}, $status',
      excludeSemantics: true,
      child: Material(
        color: context.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: seal.complete
              ? BorderSide(color: context.ink, width: 1.5)
              : BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openAlbum(context, seal.city?.id ?? '', routeId: seal.entry.id),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            child: Column(
              children: [
                Expanded(
                  child: RouteSealArt(
                    topic: seal.entry.topic,
                    heard: p.heard,
                    total: p.total,
                    complete: seal.complete,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  seal.entry.title,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.15),
                ),
                const SizedBox(height: 2),
                Text(status, maxLines: 1, style: TextStyle(fontSize: 12, color: context.inkSoft)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La portada del álbum de una ciudad y lo que lleva; al tocarla, se abre.
class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.album});

  final CityAlbum album;

  @override
  Widget build(BuildContext context) {
    final id = album.city.city.id;
    return Semantics(
      button: true,
      label:
          'Abrir el álbum de ${album.city.city.name}: ${album.pasted} de ${album.total} '
          'cromos, ${album.colored} en color',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => openAlbum(context, id),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: 128, child: AlbumCover(album: album, compact: true)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ÁLBUM DE CROMOS', style: monoLabel(weight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    '${album.pasted} de ${album.total} cromos',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${album.colored} en color · ${album.sketched} a lápiz',
                    style: TextStyle(fontSize: 14, color: context.inkSoft),
                  ),
                  Text(
                    '${album.earnedStickers} de ${album.stickers.length} pegatinas',
                    style: TextStyle(fontSize: 14, color: context.inkSoft),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => openAlbum(context, id),
                    icon: const Icon(Icons.menu_book, size: 20),
                    label: const Text('Abrir el álbum'),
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
