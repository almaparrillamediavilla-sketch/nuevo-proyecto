// Exporta el texto de cada bloque grabado, para tools/audio/align_paragraphs.py.
// Solo se ejecuta con BLOCKS_OUT definido:
//   BLOCKS_OUT=/tmp/blocks.json flutter test test/export_blocks_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/recordings.dart';

import 'content_test.dart' show loadRealRoute;

final _out = Platform.environment['BLOCKS_OUT'];

void main() {
  test('exporta los bloques', () {
    final blocks = Recordings.blocksOf(loadRealRoute());
    File(_out!).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(blocks));
  }, skip: _out == null);
}
