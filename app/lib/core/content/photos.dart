/// Fotos de las rutas (content/photos/photos.json), con su autoría y licencia.
///
/// Solo se aceptan licencias libres que permiten el uso con atribución: la
/// app muestra el crédito junto a cada foto y en «Créditos».
library;

class Photo {
  const Photo({
    required this.id,
    required this.asset,
    required this.title,
    required this.author,
    required this.license,
    required this.source,
  });

  final String id;

  /// Ruta del archivo dentro de la app.
  final String asset;

  /// Qué se ve en la foto.
  final String title;
  final String author;

  /// Nombre corto de la licencia («CC BY-SA 4.0», «Dominio público»…).
  final String license;

  /// Página de la foto en Wikimedia Commons.
  final String source;

  /// Crédito corto: «Autor · CC BY-SA 4.0 · Wikimedia Commons».
  String get credit => '$author · $license · Wikimedia Commons';
}

class PhotoIndex {
  const PhotoIndex(this.byId);

  final Map<String, Photo> byId;

  static const empty = PhotoIndex({});

  /// Licencias aceptadas (prefijos del nombre corto).
  static const allowedLicenses = ['CC BY ', 'CC BY-SA ', 'CC0', 'Public domain', 'Dominio público'];

  Photo? operator [](String? id) => id == null ? null : byId[id];

  static PhotoIndex parse(Map<String, Object?> json, {required String dir}) {
    final out = <String, Photo>{};
    for (final raw in json['photos'] as List) {
      final p = raw as Map<String, Object?>;
      final id = p['id'] as String;
      final license = p['license'] as String;
      if (!allowedLicenses.any((l) => license.startsWith(l) || license == l.trim())) {
        throw FormatException('Licencia no aceptada en la foto $id: $license');
      }
      if (!out.containsKey(id)) {
        out[id] = Photo(
          id: id,
          asset: '$dir/${p['file']}',
          title: p['title'] as String,
          author: p['author'] as String,
          license: license,
          source: p['source'] as String,
        );
      } else {
        throw FormatException('Foto repetida: $id');
      }
    }
    return PhotoIndex(out);
  }
}
