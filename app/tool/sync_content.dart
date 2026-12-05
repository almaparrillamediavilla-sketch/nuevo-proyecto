// Copia el catálogo (temáticas, ciudades y rutas), los guiones del piloto R1
// y sus grabaciones a los recursos de la app.
//
// Uso, desde app/:  dart run tool/sync_content.dart
//
// La fuente de verdad es content/cities/cordoba/pilot-r1 (contenido como
// código, ADR-010). La copia en assets/ no se versiona.
import 'dart:io';

void main() {
  final source = Directory('../content/cities/cordoba/pilot-r1');
  final target = Directory('assets/content/cordoba/r1');
  if (!source.existsSync()) {
    stderr.writeln('No encuentro ${source.path}. Ejecuta el script desde app/.');
    exitCode = 1;
    return;
  }
  if (target.existsSync()) target.deleteSync(recursive: true);
  target.createSync(recursive: true);
  var n = 0;
  for (final f in source.listSync().whereType<File>()) {
    if (!f.path.endsWith('.md')) continue;
    f.copySync('${target.path}/${f.uri.pathSegments.last}');
    n++;
  }
  // Grabaciones: el manifiesto siempre (pubspec.yaml declara la carpeta) y los
  // audios que haya.
  final audioSource = Directory('${source.path}/audio');
  final audioTarget = Directory('${target.path}/audio')..createSync();
  var audios = 0;
  if (audioSource.existsSync()) {
    for (final f in audioSource.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name != 'manifest.json' && !name.endsWith('.mp3')) continue;
      f.copySync('${audioTarget.path}/$name');
      if (name.endsWith('.mp3')) audios++;
    }
  }
  // Catálogo: el índice y el city.json de cada ciudad, en una sola carpeta.
  final catalogTarget = Directory('assets/content/cities');
  if (catalogTarget.existsSync()) catalogTarget.deleteSync(recursive: true);
  catalogTarget.createSync(recursive: true);
  File('../content/catalog.json').copySync('assets/content/catalog.json');
  var cities = 0;
  for (final dir in Directory('../content/cities').listSync().whereType<Directory>()) {
    final city = File('${dir.path}/city.json');
    if (!city.existsSync()) continue;
    city.copySync('${catalogTarget.path}/${dir.uri.pathSegments.where((s) => s.isNotEmpty).last}.json');
    cities++;
  }
  stdout.writeln(
    'Copiados el catálogo ($cities ${cities == 1 ? 'ciudad' : 'ciudades'}), '
    '$n guiones y $audios audios',
  );
}
