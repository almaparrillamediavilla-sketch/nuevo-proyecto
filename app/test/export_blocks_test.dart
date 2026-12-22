// Exporta el texto de cada bloque grabado, para tools/audio/align_paragraphs.py.
// Solo se ejecuta con BLOCKS_OUT definido; BLOCKS_ROUTE elige la ruta (por
// defecto, la piloto) y BLOCKS_CITY su ciudad (por defecto, Córdoba):
//   BLOCKS_OUT=/tmp/blocks.json BLOCKS_ROUTE=faroles flutter test test/export_blocks_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/recordings.dart';

import 'content_test.dart' show loadRealRoute;

final _out = Platform.environment['BLOCKS_OUT'];
final _route = Platform.environment['BLOCKS_ROUTE'] ?? 'pilot-r1';
final _city = Platform.environment['BLOCKS_CITY'] ?? 'cordoba';

void main() {
  test('exporta los bloques', () {
    final blocks = Recordings.blocksOf(loadRealRoute(_route, _city));
    File(_out!).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(blocks));
  }, skip: _out == null);
}
