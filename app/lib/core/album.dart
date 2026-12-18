import 'collection.dart';
import 'content/album_art.dart';
import 'content/catalog.dart';
import 'content/models.dart';
import 'content/places.dart';

export 'content/album_art.dart' show Finish, StickerShape;

/// Cómo está el cromo de una parada en el álbum.
enum CromoState {
  /// Hueco vacío, con su número.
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
    this.finish = Finish.shine,
    this.isNew = false,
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

  /// Su acabado, que se ve en color.
  final Finish finish;

  /// Conseguido, o puesto en color, desde la última vez que se miró el
  /// álbum.
  final bool isNew;

  Topic get topic => seal.entry.topic;

  /// Cómo se guarda en lo ya visto.
  String get seenKey => stop.id;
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

  /// Cromos nuevos en la página.
  int get news => slots.where((s) => s.isNew).length;

  /// Todos los cromos en color.
  bool get full => colored == slots.length;
}

/// Un sitio que sale en varias rutas, cada una con su historia: la torre
/// que en una ruta es un misterio y en otra un juego de pistas. Cada historia
/// es un cromo distinto.
class AlbumPlace {
  const AlbumPlace({required this.id, required this.name, required this.slots});

  /// El `ref` del punto en `places.json`.
  final String id;
  final String name;

  /// Sus cromos, en el orden del álbum.
  final List<AlbumSlot> slots;

  /// Las rutas que pasan por él, sin repetir.
  List<AlbumPage> routesIn(CityAlbum album) => [
    for (final p in album.pages)
      if (slots.any((s) => s.seal.entry.id == p.seal.entry.id)) p,
  ];

  int get pasted => slots.where((s) => s.state != CromoState.missing).length;

  /// Tiene todos sus cromos, en color o a lápiz.
  bool get collected => pasted == slots.length;
}

/// Una pegatina: se consigue de otras maneras que yendo a una parada.
class AlbumSticker {
  const AlbumSticker({
    required this.id,
    required this.title,
    required this.how,
    required this.earned,
    this.topic,
    this.level,
    this.place,
    this.art,
    this.finish = Finish.shine,
    this.shape = StickerShape.circle,
    this.isNew = false,
  });

  /// `place:<lugar>`, `topic:<id>` o `level:<n>`.
  final String id;
  final String title;

  /// Cómo se consigue, en una frase.
  final String how;
  final bool earned;

  /// La temática, en las de temática.
  final Topic? topic;

  /// El nivel, en las de nivel.
  final PassportLevel? level;

  /// El sitio, en las de los sitios con varias historias.
  final AlbumPlace? place;

  /// La ilustración, si ya está hecha.
  final String? art;

  /// Su acabado: holográficas las de sitio, que piden todas sus historias;
  /// con purpurina las de temática; las de los dos niveles más altos, de
  /// plata y de oro. `album.json` puede cambiarlo.
  final Finish finish;

  /// Su forma: troquelada por la silueta si su ilustración es un recorte.
  final StickerShape shape;

  /// Conseguida desde la última vez que se miró el álbum.
  final bool isNew;
}

/// El álbum de una ciudad. Sale de los sellos de parada (todo lo escuchado),
/// de los cromos en color guardados y del nivel; nada más.
class CityAlbum {
  CityAlbum._({
    required this.city,
    required this.pages,
    required this.stickers,
    required this.places,
    required this.art,
  }) : _placeOfStop = {
         for (final p in places)
           for (final s in p.slots) s.stop.id: p,
       };

  /// [places] agrupa en un sitio las paradas que comparten su punto (`ref`).
  /// [seen] es lo ya visto (ver [CityAlbum.states]); sin él, nada es nuevo.
  factory CityAlbum.of(
    CityCollection city, {
    required Map<String, DateTime> cromos,
    AlbumArt art = AlbumArt.empty,
    StopPlaces places = StopPlaces.empty,
    Map<String, String>? seen,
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
              _slot(
                ++n,
                stop,
                seal,
                cromos: cromos,
                art: art.of(stop.id),
                finish: art.finishOf(stop.id),
                seen: seen,
              ),
          ],
        ),
      );
    }
    final topics = <Topic>[];
    for (final s in city.seals) {
      if (!topics.any((t) => t.id == s.entry.topic.id)) topics.add(s.entry.topic);
    }
    final shared = _sharedPlaces(pages, places, city.city.name);
    // Con ilustración, troquelada por su silueta; sin ella, una forma que
    // va con lo que es. Nunca cuadrada. `album.json` puede elegir otra.
    StickerShape shape(String id, StickerShape fallback) =>
        art.stickerShapeOf(id) ?? (art.stickerOf(id) != null ? StickerShape.dieCut : fallback);
    return CityAlbum._(
      city: city,
      pages: pages,
      places: shared,
      art: art,
      stickers: [
        for (final (i, p) in shared.indexed)
          AlbumSticker(
            id: 'place:${p.id}',
            title: p.name,
            how: _placeHow(p, pages),
            earned: p.collected,
            place: p,
            art: art.stickerOf('place:${p.id}'),
            finish: art.stickerFinishOf('place:${p.id}') ?? Finish.holo,
            shape: shape('place:${p.id}', _placeShapes[i % _placeShapes.length]),
            isNew: _isNewSticker('place:${p.id}', p.collected, seen),
          ),
        for (final t in topics)
          AlbumSticker(
            id: 'topic:${t.id}',
            title: t.name,
            how: 'Completa una ruta de ${t.name}.',
            earned: city.seals.any((s) => s.entry.topic.id == t.id && s.complete),
            topic: t,
            art: art.stickerOf('topic:${t.id}'),
            finish: art.stickerFinishOf('topic:${t.id}') ?? Finish.glitter,
            shape: shape('topic:${t.id}', _topicShapes[t.id] ?? StickerShape.circle),
            isNew: _isNewSticker(
              'topic:${t.id}',
              city.seals.any((s) => s.entry.topic.id == t.id && s.complete),
              seen,
            ),
          ),
        for (final l in passportLevels.skip(1))
          AlbumSticker(
            id: 'level:${l.rank}',
            title: l.name,
            how: 'Llega al nivel ${l.name}: ${l.rule}.',
            earned: city.level.rank >= l.rank,
            level: l,
            art: art.stickerOf('level:${l.rank}'),
            finish:
                art.stickerFinishOf('level:${l.rank}') ??
                switch (passportLevels.length - 1 - l.rank) {
                  0 => Finish.gold,
                  1 => Finish.silver,
                  _ => Finish.shine,
                },
            shape: shape('level:${l.rank}', _levelShapes[(l.rank - 1) % _levelShapes.length]),
            isNew: _isNewSticker('level:${l.rank}', city.level.rank >= l.rank, seen),
          ),
      ],
    );
  }

  static const _placeShapes = [
    StickerShape.arch,
    StickerShape.blob,
    StickerShape.rosette,
    StickerShape.shield,
    StickerShape.circle,
  ];
  static const _topicShapes = {
    'misterio': StickerShape.arch,
    'capas': StickerShape.shield,
    'amor-y-palabra': StickerShape.heart,
    'oficios-y-sabores': StickerShape.rosette,
    'temporada': StickerShape.burst,
    'en-familia': StickerShape.blob,
  };

  /// Del primer nivel al último: el de oro, en estallido.
  static const _levelShapes = [
    StickerShape.circle,
    StickerShape.blob,
    StickerShape.shield,
    StickerShape.rosette,
    StickerShape.burst,
  ];

  /// Los sitios por los que pasa más de una ruta: primero los de más rutas.
  static List<AlbumPlace> _sharedPlaces(List<AlbumPage> pages, StopPlaces places, String city) {
    final byRef = <String, List<AlbumSlot>>{};
    for (final s in pages.expand((p) => p.slots)) {
      final ref = places.refs[s.stop.id];
      if (ref != null) byRef.putIfAbsent(ref, () => []).add(s);
    }
    int routes(List<AlbumSlot> slots) => slots.map((s) => s.seal.entry.id).toSet().length;
    final out = [
      for (final MapEntry(key: ref, value: slots) in byRef.entries)
        if (routes(slots) > 1) AlbumPlace(id: ref, name: placeName(ref, city), slots: slots),
    ];
    out.sort((a, b) {
      final by = routes(b.slots).compareTo(routes(a.slots));
      return by != 0 ? by : a.slots.first.number.compareTo(b.slots.first.number);
    });
    return out;
  }

  static String _placeHow(AlbumPlace p, List<AlbumPage> pages) {
    final titles = [
      for (final page in pages)
        if (p.slots.any((s) => s.seal.entry.id == page.seal.entry.id)) '«${page.seal.entry.title}»',
    ];
    final list = titles.length == 1
        ? titles.first
        : '${titles.sublist(0, titles.length - 1).join(', ')} y ${titles.last}';
    return 'Consigue sus ${p.slots.length} cromos: aquí se cuentan historias de $list.';
  }

  static bool _isNewSticker(String id, bool earned, Map<String, String>? seen) =>
      earned && seen != null && seen[id] != 'earned';

  static AlbumSlot _slot(
    int number,
    StopContent stop,
    RouteSeal seal, {
    required Map<String, DateTime> cromos,
    CromoArt? art,
    Finish finish = Finish.shine,
    Map<String, String>? seen,
  }) {
    final there = cromos[stop.id];
    final heard = seal.stamps[stop.id];
    final state = there != null
        ? CromoState.color
        : heard != null
        ? CromoState.sketch
        : CromoState.missing;
    return AlbumSlot(
      number: number,
      stop: stop,
      seal: seal,
      state: state,
      at: there ?? heard,
      art: art,
      finish: finish,
      isNew: state != CromoState.missing && seen != null && seen[stop.id] != state.name,
    );
  }

  final CityCollection city;
  final List<AlbumPage> pages;
  final List<AlbumSticker> stickers;

  /// Los sitios que salen en varias rutas.
  final List<AlbumPlace> places;

  /// Las ilustraciones y fondos que ya están hechos.
  final AlbumArt art;

  final Map<String, AlbumPlace> _placeOfStop;

  /// El sitio de un cromo, si sale en más de una ruta.
  AlbumPlace? placeOf(AlbumSlot slot) => _placeOfStop[slot.stop.id];

  /// El fondo hecho para la página de una ruta, si lo hay.
  String? backgroundOf(AlbumPage page) => art.pageOf(page.seal.content.key);

  Iterable<AlbumSlot> get slots => pages.expand((p) => p.slots);
  int get total => slots.length;
  int get colored => slots.where((s) => s.state == CromoState.color).length;
  int get sketched => slots.where((s) => s.state == CromoState.sketch).length;
  int get pasted => colored + sketched;
  int get earnedStickers => stickers.where((s) => s.earned).length;

  /// Cromos y pegatinas nuevos.
  int get news => slots.where((s) => s.isNew).length + newStickers;
  int get newStickers => stickers.where((s) => s.isNew).length;

  /// Cómo está ahora cada cromo pegado y cada pegatina conseguida, para
  /// guardarlo como visto.
  Map<String, String> get states => {
    for (final s in slots)
      if (s.state != CromoState.missing) s.seenKey: s.state.name,
    for (final s in stickers)
      if (s.earned) s.id: 'earned',
  };

  /// Ilustraciones hechas, de las que hay que hacer.
  int get illustrated => slots.where((s) => s.art != null).length;

  /// La página de una ruta.
  AlbumPage? pageOf(String routeId) => pages.where((p) => p.seal.entry.id == routeId).firstOrNull;
}
