// Copia el contenido a los recursos de la app: el catálogo, los guiones y
// audios de cada ruta que se puede recorrer y las fotos.
//
// Uso, desde app/:  dart run tool/sync_content.dart
//
// La fuente de verdad es content/ (contenido como código, ADR-010). La copia
// en assets/ no se versiona. Las carpetas se aplanan para no tener que
// declarar cada ruta en pubspec.yaml:
//   content/cities/<ciudad>/<guiones>/X.md     → assets/content/routes/<guiones>--X.md
//   content/cities/<ciudad>/<guiones>/audio/X  → assets/content/audio/<guiones>--X
//   content/cities/<ciudad>/places.json        → assets/content/cities/<ciudad>-places.json
//   content/cities/<ciudad>/map.json           → assets/content/cities/<ciudad>-map.json
//   content/cities/<ciudad>/album/album.json   → assets/content/album/<ciudad>.json
//   content/cities/<ciudad>/album/X.webp       → assets/content/album/<ciudad>--X.webp
//   content/photos/X                           → assets/content/photos/X
//   content/intro/audio/intro.mp3              → assets/content/audio/intro.mp3
//   content/intro/audio/manifest.json          → assets/content/audio/intro--manifest.json
// y assets/content/routes/index.json dice qué archivos tiene cada ruta.
// Solo se copian las ciudades activas: la app no lee las propuestas.
import 'dart:convert';
import 'dart:io';

void main() {
  final content = Directory('../content');
  if (!File('${content.path}/catalog.json').existsSync()) {
    stderr.writeln('No encuentro ../content. Ejecuta el script desde app/.');
    exitCode = 1;
    return;
  }
  Directory fresh(String path) {
    final d = Directory(path);
    if (d.existsSync()) d.deleteSync(recursive: true);
    return d..createSync(recursive: true);
  }

  // Restos del formato anterior (una sola ruta en assets/content/cordoba).
  final old = Directory('assets/content/cordoba');
  if (old.existsSync()) old.deleteSync(recursive: true);

  final cities = fresh('assets/content/cities');
  final routes = fresh('assets/content/routes');
  final audio = fresh('assets/content/audio');
  final photos = fresh('assets/content/photos');
  final album = fresh('assets/content/album');
  File('${content.path}/catalog.json').copySync('assets/content/catalog.json');

  final catalog = jsonDecode(File('${content.path}/catalog.json').readAsStringSync()) as Map;
  final active = {
    for (final c in catalog['cities'] as List)
      if (c case {'id': final String id, 'status': 'activa'}) id,
  };
  final index = <String, List<String>>{};
  var audios = 0;
  for (final dir in Directory('${content.path}/cities').listSync().whereType<Directory>()) {
    final cityFile = File('${dir.path}/city.json');
    if (!cityFile.existsSync()) continue;
    final cityId = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (!active.contains(cityId)) continue;
    cityFile.copySync('${cities.path}/$cityId.json');
    final placesFile = File('${dir.path}/places.json');
    if (placesFile.existsSync()) placesFile.copySync('${cities.path}/$cityId-places.json');
    final mapFile = File('${dir.path}/map.json');
    if (mapFile.existsSync()) mapFile.copySync('${cities.path}/$cityId-map.json');
    // Ilustraciones del álbum: album.json y sus imágenes, como <ciudad>--X.
    final albumSource = Directory('${dir.path}/album');
    if (File('${albumSource.path}/album.json').existsSync()) {
      File('${albumSource.path}/album.json').copySync('${album.path}/$cityId.json');
      for (final f in albumSource.listSync().whereType<File>()) {
        final name = f.uri.pathSegments.last;
        if (name.endsWith('.webp') || name.endsWith('.png') || name.endsWith('.jpg')) {
          f.copySync('${album.path}/$cityId--$name');
        }
      }
    }
    final city = jsonDecode(cityFile.readAsStringSync()) as Map<String, Object?>;
    for (final r in city['routes'] as List) {
      final key = (r as Map<String, Object?>)['scripts'] as String?;
      if (key == null) continue;
      if (index.containsKey(key)) {
        stderr.writeln('Dos rutas usan la carpeta de guiones $key');
        exitCode = 1;
        return;
      }
      final source = Directory('${dir.path}/$key');
      if (!source.existsSync()) {
        stderr.writeln('Falta la carpeta ${source.path}');
        exitCode = 1;
        return;
      }
      final files = [
        for (final f in source.listSync().whereType<File>())
          if (f.path.endsWith('.md')) f.uri.pathSegments.last,
      ]..sort();
      for (final f in files) {
        File('${source.path}/$f').copySync('${routes.path}/$key--$f');
      }
      index[key] = files;
      final audioSource = Directory('${source.path}/audio');
      if (!audioSource.existsSync()) continue;
      for (final f in audioSource.listSync().whereType<File>()) {
        final name = f.uri.pathSegments.last;
        if (name != 'manifest.json' && !name.endsWith('.mp3')) continue;
        f.copySync('${audio.path}/$key--$name');
        if (name.endsWith('.mp3')) audios++;
      }
    }
  }
  // La intro de la primera vez, que se graba como una ruta.
  final intro = Directory('${content.path}/intro/audio');
  if (intro.existsSync()) {
    File('${intro.path}/intro.mp3').copySync('${audio.path}/intro.mp3');
    File('${intro.path}/manifest.json').copySync('${audio.path}/intro--manifest.json');
  }
  File('${routes.path}/index.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(index));

  var pics = 0;
  final photoSource = Directory('${content.path}/photos');
  if (photoSource.existsSync()) {
    for (final f in photoSource.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name != 'photos.json' && !name.endsWith('.jpg')) continue;
      f.copySync('${photos.path}/$name');
      if (name.endsWith('.jpg')) pics++;
    }
  }
  stdout.writeln(
    'Copiados el catálogo, ${index.length} '
    '${index.length == 1 ? 'ruta' : 'rutas'}, $audios audios y $pics fotos',
  );
}
