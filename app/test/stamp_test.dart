import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruta_app/core/ui/stamp.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;

void main() {
  test('nombre del borde: sin «Pista», sin subtítulo y sin la segunda mitad larga', () {
    expect(stampLabel('Pista 2: el puente y su ángel'), 'EL PUENTE Y SU ÁNGEL');
    expect(stampLabel('Mezquita-Catedral, por fuera'), 'MEZQUITA-CATEDRAL');
    expect(stampLabel('Plaza del Potro (opcional)'), 'PLAZA DEL POTRO');
    expect(stampLabel('Puente Romano y Molino de la Albolafia'), 'PUENTE ROMANO');
    expect(stampLabel('Zambombas y turrón'), 'ZAMBOMBAS Y TURRÓN');
  });

  test('el dibujo sale del lugar; si no hay pista, de la temática', () {
    expect(stampMotif('Torre de la Malmuerta', 'misterio'), Icons.fort);
    expect(
      stampMotif('Triunfo de San Rafael, junto a la Puerta del Puente', 'misterio'),
      Icons.auto_awesome,
    );
    expect(stampMotif('Molino de la Albolafia', 'capas'), Icons.settings);
    expect(stampMotif('Un sitio cualquiera', 'oficios-y-sabores'), Icons.handyman);
  });

  test('cada parada de cada ruta tiene un sello distinto', () {
    final catalog = loadRealCatalog();
    final motifs = <IconData>{};
    var total = 0;
    for (final e in catalog.playable) {
      final r = loadRealRoute(e.scripts!);
      final designs = [
        for (final (i, s) in r.stops.indexed)
          StampDesign.of(routeKey: r.key, topic: e.topic, stop: s, index: i),
      ];
      for (var i = 1; i < designs.length; i++) {
        expect(designs[i].shape, isNot(designs[i - 1].shape), reason: '${r.key} parada ${i + 1}');
      }
      final keys = {for (final d in designs) (d.shape, d.motif, d.label)};
      expect(keys, hasLength(designs.length), reason: r.key);
      for (final d in designs) {
        expect(d.label, isNotEmpty);
        expect(d.tilt.abs(), lessThanOrEqualTo(0.21));
        motifs.add(d.motif);
      }
      // Misma ruta, misma tinta; y el diseño no cambia de una vez a otra.
      expect(designs.map((d) => d.ink).toSet(), hasLength(1));
      final again = StampDesign.of(routeKey: r.key, topic: e.topic, stop: r.stops.first, index: 0);
      expect(again.shape, designs.first.shape);
      expect(again.tilt, designs.first.tilt);
      total += designs.length;
    }
    expect(total, greaterThan(60));
    expect(motifs.length, greaterThanOrEqualTo(30));
  });
}
