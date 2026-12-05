// Copia los guiones del piloto R1 a los recursos de la app.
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
  stdout.writeln('Copiados $n archivos a ${target.path}');
}
