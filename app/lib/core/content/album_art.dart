/// Ilustraciones del álbum de una ciudad, de
/// `content/cities/<ciudad>/album/album.json`. Son ilustraciones hechas a
/// partir de lo que cuenta cada parada: no son imágenes históricas, y la app
/// lo dice junto a cada una. Mientras una parada no tiene la suya, el cromo
/// se dibuja con el motivo de su sello.
///
/// También dice el acabado de cada cromo y pegatina ([Finish]), aunque aún
/// no tenga ilustración.
class AlbumArt {
  const AlbumArt(
    this._cromos, [
    this._stickers = const {},
    this._pages = const {},
    this._finishes = const {},
    this._stickerFinishes = const {},
    this._stickerShapes = const {},
  ]);

  final Map<String, CromoArt> _cromos;
  final Map<String, String> _stickers;
  final Map<String, String> _pages;
  final Map<String, Finish> _finishes;
  final Map<String, Finish> _stickerFinishes;
  final Map<String, StickerShape> _stickerShapes;

  static const empty = AlbumArt({});

  /// La ilustración del cromo de una parada, si ya está hecha.
  CromoArt? of(String stopId) => _cromos[stopId];

  /// La de una pegatina (`topic:<id>`, `level:<n>` o `place:<lugar>`), si
  /// ya está hecha.
  String? stickerOf(String id) => _stickers[id];

  /// El fondo de la página de una ruta (por su clave, la carpeta de la
  /// ruta), si ya está hecho. Sin él, la app dibuja uno según la temática.
  String? pageOf(String routeKey) => _pages[routeKey];

  /// El acabado del cromo de una parada: con brillo si no se dice otro.
  Finish finishOf(String stopId) => _finishes[stopId] ?? Finish.shine;

  /// El acabado de una pegatina, si `album.json` lo dice.
  Finish? stickerFinishOf(String id) => _stickerFinishes[id];

  /// La forma de una pegatina, si `album.json` la dice.
  StickerShape? stickerShapeOf(String id) => _stickerShapes[id];

  int get length => _cromos.length;

  AlbumArt merge(AlbumArt other) => AlbumArt(
    {..._cromos, ...other._cromos},
    {..._stickers, ...other._stickers},
    {..._pages, ...other._pages},
    {..._finishes, ...other._finishes},
    {..._stickerFinishes, ...other._stickerFinishes},
    {..._stickerShapes, ...other._stickerShapes},
  );

  /// [dir]: carpeta de los recursos; los archivos van como `<ciudad>--<archivo>`.
  static AlbumArt parse(Map<String, Object?> json, {required String dir, required String city}) {
    final made = json['made'] as String? ?? '';
    final cromos = <String, CromoArt>{};
    final finishes = <String, Finish>{};
    final listed = <String>{};
    for (final raw in json['cromos'] as List? ?? const []) {
      final c = raw as Map<String, Object?>;
      final stop = c['stop'] as String;
      if (!listed.add(stop)) throw FormatException('Cromo repetido: $stop');
      if (c['file'] case final String file) {
        cromos[stop] = CromoArt(asset: '$dir/$city--$file', made: c['made'] as String? ?? made);
      }
      if (c['finish'] case final String finish) finishes[stop] = Finish.parse(finish);
    }
    final stickers = <String, String>{};
    final stickerFinishes = <String, Finish>{};
    final stickerShapes = <String, StickerShape>{};
    final named = <String>{};
    for (final raw in json['stickers'] as List? ?? const []) {
      final c = raw as Map<String, Object?>;
      final id = c['id'] as String;
      if (!named.add(id)) throw FormatException('Pegatina repetida: $id');
      if (c['file'] case final String file) stickers[id] = '$dir/$city--$file';
      if (c['finish'] case final String finish) stickerFinishes[id] = Finish.parse(finish);
      if (c['shape'] case final String shape) stickerShapes[id] = StickerShape.parse(shape);
    }
    final pages = <String, String>{};
    for (final raw in json['pages'] as List? ?? const []) {
      final p = raw as Map<String, Object?>;
      final route = p['route'] as String;
      if (pages.containsKey(route)) throw FormatException('Fondo repetido: $route');
      pages[route] = '$dir/$city--${p['file']}';
    }
    return AlbumArt(cromos, stickers, pages, finishes, stickerFinishes, stickerShapes);
  }
}

/// La ilustración de un cromo.
class CromoArt {
  const CromoArt({required this.asset, this.made = ''});

  final String asset;

  /// Con qué se hizo («Google Flow»), para decirlo en el cromo.
  final String made;
}

/// El acabado de un cromo o de una pegatina, que se ve cuando está en
/// color: va con lo que dibuja (lo que brilla en su historia, una corona o
/// una luz de luna), no con la suerte. Sin sobres: cada uno sale siempre igual.
enum Finish {
  /// Papel satinado con un reflejo: el de casi todos.
  shine('con brillo', 'brillo'),

  /// Lámina plateada: el borde de plata y un reflejo frío.
  silver('plateado', 'plata'),

  /// Lámina dorada.
  gold('dorado', 'oro'),

  /// Holográfico: un arcoíris que se mueve con la luz.
  holo('holográfico', 'holo'),

  /// Con purpurina: puntos que brillan por todo el cromo.
  glitter('con purpurina', 'purpurina');

  const Finish(this.label, this.json);

  /// Cómo se dice: «un cromo dorado».
  final String label;

  /// Cómo se escribe en `album.json`.
  final String json;

  /// Uno de los especiales, no el brillo de todos.
  bool get special => this != shine;

  static Finish parse(String value) => values.firstWhere(
    (f) => f.json == value,
    orElse: () => throw FormatException('Acabado desconocido: $value'),
  );
}

/// La forma de una pegatina. Ninguna es cuadrada: las que tienen su
/// ilustración van troqueladas por la silueta del dibujo; las demás, con
/// una de estas formas.
enum StickerShape {
  /// Recortada por la silueta del dibujo, con borde blanco alrededor. Es la
  /// de las ilustraciones hechas como recorte (sin fondo).
  dieCut('troquel'),
  circle('circulo'),

  /// Círculo con el borde ondulado, como una escarapela.
  rosette('roseta'),

  /// Estallido de puntas.
  burst('estrella'),
  shield('escudo'),

  /// Arco de puerta: recto abajo y medio punto arriba.
  arch('arco'),
  heart('corazon'),

  /// Mancha orgánica, como las formas de las portadas.
  blob('mancha');

  const StickerShape(this.json);

  /// Cómo se escribe en `album.json`.
  final String json;

  static StickerShape parse(String value) => values.firstWhere(
    (s) => s.json == value,
    orElse: () => throw FormatException('Forma desconocida: $value'),
  );
}
