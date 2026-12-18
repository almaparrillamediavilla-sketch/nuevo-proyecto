import 'collection.dart';
import 'content/album_art.dart';
import 'content/catalog.dart';
import 'content/models.dart';

/// Cómo está el cromo de una parada en el álbum.
enum CromoState {
  /// Hueco vacío: «pega aquí».
  missing,

  /// Escuchada desde otro sitio (por ejemplo, probando la ruta en casa):
  /// el cromo está a lápiz.
  sketch,

  /// Escuchada estando allí: el cromo en color.
  color,
}

/// Un hueco del álbum: el cromo de una parada.
class AlbumSlot {
  const AlbumSlot({
    required this.number,
    required this.stop,
    required this.seal,
    required this.state,
    this.at,
    this.art,
  });

  /// Número del cromo en el álbum de la ciudad, desde 1.
  final int number;
  final StopContent stop;

  /// La ruta de la página.
  final RouteSeal seal;
  final CromoState state;

  /// Cuándo se consiguió: en color, cuando se escuchó allí; a lápiz, cuando
  /// se escuchó.
  final DateTime? at;

  /// La ilustración, si ya está hecha.
  final CromoArt? art;

  Topic get topic => seal.entry.topic;
}

/// Una página del álbum: una ruta, con un hueco por parada y su sello.
class AlbumPage {
  const AlbumPage({required this.number, required this.seal, required this.slots});

  /// Número de página, contando la portada como la 1.
  final int number;
  final RouteSeal seal;
  final List<AlbumSlot> slots;

  int get colored => slots.where((s) => s.state == CromoState.color).length;
  int get sketched => slots.where((s) => s.state == CromoState.sketch).length;
  int get pasted => colored + sketched;

  /// Todos los cromos en color.
  bool get full => colored == slots.length;
}

/// Una pegatina: se consigue de otras maneras que yendo a las paradas.
class AlbumSticker {
  const AlbumSticker({
    required this.id,
    required this.title,
    required this.how,
    required this.earned,
    this.topic,
    this.level,
    this.art,
  });

  /// `topic:<id>` o `level:<n>`.
  final String id;
  final String title;

  /// Cómo se consigue, en una frase.
  final String how;
  final bool earned;

  /// La temática, en las de temática.
  final Topic? topic;

  /// El nivel, en las de nivel.
  final PassportLevel? level;

  /// La ilustración, si ya está hecha.
  final String? art;
}

/// El álbum de una ciudad. Sale de los sellos de parada (todo lo escuchado),
/// de los cromos en color guardados y del nivel; nada más.
class CityAlbum {
  CityAlbum._({required this.city, required this.pages, required this.stickers});

  factory CityAlbum.of(
    CityCollection city, {
    required Map<String, DateTime> cromos,
    AlbumArt art = AlbumArt.empty,
  }) {
    var n = 0;
    final pages = <AlbumPage>[];
    for (final (i, seal) in city.seals.indexed) {
      pages.add(
        AlbumPage(
          number: i + 2,
          seal: seal,
          slots: [
            for (final stop in seal.content.stops)
              _slot(++n, stop, seal, cromos: cromos, art: art.of(stop.id)),
          ],
        ),
      );
    }
    final topics = <Topic>[];
    for (final s in city.seals) {
      if (!topics.any((t) => t.id == s.entry.topic.id)) topics.add(s.entry.topic);
    }
    return CityAlbum._(
      city: city,
      pages: pages,
      stickers: [
        for (final t in topics)
          AlbumSticker(
            id: 'topic:${t.id}',
            title: t.name,
            how: 'Completa una ruta de ${t.name}.',
            earned: city.seals.any((s) => s.entry.topic.id == t.id && s.complete),
            topic: t,
            art: art.stickerOf('topic:${t.id}'),
          ),
        for (final l in passportLevels.skip(1))
          AlbumSticker(
            id: 'level:${l.rank}',
            title: l.name,
            how: 'Llega al nivel ${l.name}: ${l.rule}.',
            earned: city.level.rank >= l.rank,
            level: l,
            art: art.stickerOf('level:${l.rank}'),
          ),
      ],
    );
  }

  static AlbumSlot _slot(
    int number,
    StopContent stop,
    RouteSeal seal, {
    required Map<String, DateTime> cromos,
    CromoArt? art,
  }) {
    final there = cromos[stop.id];
    final heard = seal.stamps[stop.id];
    return AlbumSlot(
      number: number,
      stop: stop,
      seal: seal,
      state: there != null
          ? CromoState.color
          : heard != null
          ? CromoState.sketch
          : CromoState.missing,
      at: there ?? heard,
      art: art,
    );
  }

  final CityCollection city;
  final List<AlbumPage> pages;
  final List<AlbumSticker> stickers;

  Iterable<AlbumSlot> get slots => pages.expand((p) => p.slots);
  int get total => slots.length;
  int get colored => slots.where((s) => s.state == CromoState.color).length;
  int get sketched => slots.where((s) => s.state == CromoState.sketch).length;
  int get pasted => colored + sketched;
  int get earnedStickers => stickers.where((s) => s.earned).length;

  /// Ilustraciones hechas, de las que hay que hacer.
  int get illustrated => slots.where((s) => s.art != null).length;

  /// La página de una ruta.
  AlbumPage? pageOf(String routeId) => pages.where((p) => p.seal.entry.id == routeId).firstOrNull;
}
