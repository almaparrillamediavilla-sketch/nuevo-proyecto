/// Ilustraciones del álbum de una ciudad, de
/// `content/cities/<ciudad>/album/album.json`. Son ilustraciones hechas a
/// partir de lo que cuenta cada parada: no son imágenes históricas, y la app
/// lo dice junto a cada una. Mientras una parada no tiene la suya, el cromo
/// se dibuja con el motivo de su sello.
class AlbumArt {
  const AlbumArt(this._cromos, [this._stickers = const {}]);

  final Map<String, CromoArt> _cromos;
  final Map<String, String> _stickers;

  static const empty = AlbumArt({});

  /// La ilustración del cromo de una parada, si ya está hecha.
  CromoArt? of(String stopId) => _cromos[stopId];

  /// La de una pegatina (`topic:<id>` o `level:<n>`), si ya está hecha.
  String? stickerOf(String id) => _stickers[id];

  int get length => _cromos.length;

  AlbumArt merge(AlbumArt other) =>
      AlbumArt({..._cromos, ...other._cromos}, {..._stickers, ...other._stickers});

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
    return AlbumArt(cromos, stickers);
  }
}

/// La ilustración de un cromo.
class CromoArt {
  const CromoArt({required this.asset, this.made = ''});

  final String asset;

  /// Con qué se hizo («Google Flow»), para decirlo en el cromo.
  final String made;
}
