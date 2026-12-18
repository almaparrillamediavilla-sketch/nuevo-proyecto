/// Ilustraciones del álbum de una ciudad, de
/// `content/cities/<ciudad>/album/album.json`. Son ilustraciones hechas a
/// partir de lo que cuenta cada parada: no son imágenes históricas, y la app
/// lo dice junto a cada una. Mientras una parada no tiene la suya, el cromo
/// se dibuja con el motivo de su sello.
class AlbumArt {
  const AlbumArt(this._cromos, [this._stickers = const {}, this._pages = const {}]);

  final Map<String, CromoArt> _cromos;
  final Map<String, String> _stickers;
  final Map<String, String> _pages;

  static const empty = AlbumArt({});

  /// La ilustración del cromo de una parada, si ya está hecha.
  CromoArt? of(String stopId) => _cromos[stopId];

  /// La de una pegatina (`topic:<id>`, `level:<n>` o `place:<lugar>`), si
  /// ya está hecha.
  String? stickerOf(String id) => _stickers[id];

  /// El fondo de la página de una ruta (por su clave, la carpeta de la
  /// ruta), si ya está hecho. Sin él, la app dibuja uno según la temática.
  String? pageOf(String routeKey) => _pages[routeKey];

  int get length => _cromos.length;

  AlbumArt merge(AlbumArt other) => AlbumArt(
    {..._cromos, ...other._cromos},
    {..._stickers, ...other._stickers},
    {..._pages, ...other._pages},
  );

  /// [dir]: carpeta de los recursos; los archivos van como `<ciudad>--<archivo>`.
  static AlbumArt parse(Map<String, Object?> json, {required String dir, required String city}) {
    final made = json['made'] as String? ?? '';
    final cromos = <String, CromoArt>{};
    for (final raw in json['cromos'] as List? ?? const []) {
      final c = raw as Map<String, Object?>;
      final stop = c['stop'] as String;
      if (cromos.containsKey(stop)) throw FormatException('Cromo repetido: $stop');
      cromos[stop] = CromoArt(
        asset: '$dir/$city--${c['file']}',
        made: c['made'] as String? ?? made,
      );
    }
    final stickers = <String, String>{
      for (final raw in json['stickers'] as List? ?? const [])
        (raw as Map<String, Object?>)['id'] as String: '$dir/$city--${raw['file']}',
    };
    final pages = <String, String>{};
    for (final raw in json['pages'] as List? ?? const []) {
      final p = raw as Map<String, Object?>;
      final route = p['route'] as String;
      if (pages.containsKey(route)) throw FormatException('Fondo repetido: $route');
      pages[route] = '$dir/$city--${p['file']}';
    }
    return AlbumArt(cromos, stickers, pages);
  }
}

/// La ilustración de un cromo.
class CromoArt {
  const CromoArt({required this.asset, this.made = ''});

  final String asset;

  /// Con qué se hizo («Google Flow»), para decirlo en el cromo.
  final String made;
}
