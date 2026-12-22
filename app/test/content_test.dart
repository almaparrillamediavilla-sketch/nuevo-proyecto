import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/content/content_repository.dart';
import 'package:ruta_app/core/content/models.dart';
import 'package:ruta_app/core/content/script_parser.dart';
import 'package:trigger_engine/trigger_engine.dart';

/// Lee los guiones reales de una ruta del repositorio (no la copia de assets).
RouteContent loadRealRoute([String key = 'pilot-r1', String city = 'cordoba']) {
  final dir = Directory('../content/cities/$city/$key');
  return ContentRepository.buildRoute(
    key: key,
    files: {
      for (final f in dir.listSync().whereType<File>())
        if (f.path.endsWith('.md')) f.uri.pathSegments.last: f.readAsStringSync(),
    },
  );
}

void main() {
  final route = loadRealRoute();

  test('título y paradas de la ruta', () {
    expect(route.title, 'Lo que se cuenta y lo que se sabe');
    expect(route.stops.map((s) => s.title), [
      'Torre de la Malmuerta',
      'Plaza de Capuchinos y Cristo de los Faroles',
      'Cuesta del Bailío',
      'Plaza del Potro',
    ]);
    expect(route.stops.map((s) => s.optional), [false, false, false, true]);
    expect(route.mainStops, hasLength(3));
  });

  test('modo de activación y duración de cada parada', () {
    expect(route.intro.mode, ActivationMode.manual);
    expect(route.stops.map((s) => s.mode), [
      ActivationMode.semiAutomatic,
      ActivationMode.semiAutomatic,
      ActivationMode.automatic,
      ActivationMode.automatic,
    ]);
    expect(route.stops.map((s) => s.duration.inSeconds), [205, 175, 75, 105]);
    expect(route.intro.duration.inSeconds, 50);
  });

  test('segmentos y naturalezas', () {
    final torre = route.stops.first;
    expect(torre.segments.map((s) => s.id), ['1.1', '1.2', '1.3', '1.4', '1.5', '1.6', '1.7']);
    expect(torre.segments[1].natures, [Nature.legend]);
    expect(torre.segments[2].natures, [Nature.recreation]);
    expect(torre.segments[5].natures, [Nature.documented, Nature.legend]);
    expect(torre.segments[6].natures, [Nature.interpretation]);
    expect(route.stops[1].segments.first.natures, [Nature.orientation]);
    expect(route.stops[1].segments.first.seals, isEmpty);
    expect(route.intro.segments.single.paragraphs, hasLength(5));
  });

  test('el texto locutado no arrastra marcado de Markdown', () {
    for (final stop in [route.intro, ...route.stops]) {
      for (final s in stop.segments) {
        for (final p in s.paragraphs) {
          expect(p, isNot(contains('*')), reason: '${s.id}: $p');
          expect(p, isNot(startsWith('>')), reason: s.id);
          expect(p, isNot(contains('](')), reason: s.id);
        }
      }
    }
    expect(
      route.stops.first.segments[3].paragraphs[1],
      startsWith('Mira bajo el arco: hay una lápida'),
    );
    expect(route.stops[3].segments.first.paragraphs.first, contains('Quijote'));
  });

  test('qué mirar en cada parada', () {
    expect(route.stops.map((s) => s.observation), [
      'La lápida bajo el arco',
      'Los ocho faroles y la placa de 1794',
      'La escalinata, la fuente y la fachada de la Casa del Bailío',
      'El potro de la fuente, la posada y el triunfo de San Rafael',
    ]);
  });

  test('nota del tramo previo a la parada opcional', () {
    expect(
      route.stops[3].walkNote,
      'Unos 10 minutos a pie desde el final de la Cuesta del Bailío.',
    );
    expect(route.stops.first.walkNote, isNull);
  });

  test('cierre en dos versiones y fuentes', () {
    expect(route.closingFull.paragraphs.first, contains('Cervantes'));
    expect(route.closingShort.paragraphs.first, isNot(contains('Cervantes')));
    expect(route.sources.map((s) => s.id), contains('F15'));
    expect(route.sources, hasLength(15));
    final f4 = route.sources.firstWhere((s) => s.id == 'F4');
    expect(f4.status, startsWith('No consultada'));
    expect(f4.citation, isNot(contains('](')));
  });

  test('un cierre de varios apartados se dice entero', () {
    final manos = loadRealRoute('manos');
    expect(identical(manos.closingFull, manos.closingShort), isTrue);
    expect(manos.closingFull.paragraphs, hasLength(3));
    expect(manos.closingFull.paragraphs.first, startsWith('Una última palabra'));
    expect(manos.closingFull.paragraphs.last, startsWith('Aquí termina el paseo'));
    expect(manos.closingFull.seals, [Nature.documented]);
  });

  test('la duración total ronda los 10 minutos', () {
    expect(route.totalDuration.inMinutes, inInclusiveRange(9, 10));
  });

  group('dirección de locución y diálogos', () {
    const stop = """# 09 · Prueba

| Campo | Valor |
|---|---|
| Modo de activación | Manual |
| Duración estimada | ≈ 0 min 30 s |

## Guion

### 9.1 · Recreación · F1

> [whispers] Es de noche. [slowly] Nadie ve nada, dice [F1](fuentes.md).

🔊 **Efecto:** tres golpes en una puerta de madera.

> **Alcaide:** [deep voice] ¡Abrid la puerta!
>
> **Narradora:** Y la puerta no se abre.
>
> Silencio.
""";

    test('las marcas entre corchetes no se leen ni se ven', () {
      expect(
        ScriptParser.spokenText('[whispers] Es de noche. [slowly] Nadie ve nada.'),
        'Es de noche. Nadie ve nada.',
      );
      final seg = const ScriptParser().parseStop('x/09-prueba', stop).segments.single;
      expect(seg.paragraphs.first, 'Es de noche. Nadie ve nada, dice F1.');
      expect(seg.paragraphs[1], '¡Abrid la puerta!');
    });

    test('cada párrafo sabe quién habla', () {
      final seg = const ScriptParser().parseStop('x/09-prueba', stop).segments.single;
      expect(
        [for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i)],
        [null, 'Alcaide', 'Narradora', null],
      );
      expect(seg.paragraphs[2], 'Y la puerta no se abre.');
    });

    test('las indicaciones de sonido no se leen ni se ven', () {
      final seg = const ScriptParser().parseStop('x/09-prueba', stop).segments.single;
      expect(seg.paragraphs, hasLength(4));
      expect(seg.paragraphs.join(' '), isNot(contains('golpes')));
    });
  });

  // Todas las rutas con guiones de todas las ciudades, también las que aún se
  // preparan (como las de una ciudad propuesta): el formato es el mismo.
  test('el borrador de Granada: paradas, la opcional y sus dos fuentes', () {
    final r = loadRealRoute('mano-y-llave', 'granada');
    expect(r.title, 'La mano y la llave');
    expect(r.stops.map((s) => s.title), [
      'Cuesta de Gomérez',
      'Puerta de las Granadas',
      'Puerta de la Justicia',
      'Puerta de los Siete Suelos',
    ]);
    expect(r.stops.map((s) => s.optional), [false, false, false, true]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
  });

  test('el Realejo: tres paradas, del túnel a la cruz, con tres fuentes', () {
    final r = loadRealRoute('tres-favores', 'granada');
    expect(r.title, 'Tres favores en el Realejo');
    expect(r.stops.map((s) => s.title), [
      'Casa de los Tiros',
      'Iglesia de San Cecilio',
      'Campo del Príncipe: el Cristo de los Favores',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3']);
  });

  test('Bib-Rambla: la puerta, el incendio y la alhóndiga, con sus dos fuentes', () {
    final r = loadRealRoute('orejas-y-fuego', 'granada');
    expect(r.title, 'Orejas, cuchillos y fuego');
    expect(r.stops.map((s) => s.title), [
      'Donde estuvo el Arco de las Orejas',
      'Alcaicería',
      'Corral del Carbón',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
  });

  test('Sacromonte: de la torre de la catedral a la abadía, con dos fuentes', () {
    final r = loadRealRoute('libros-de-plomo', 'granada');
    expect(r.title, 'Los libros de plomo');
    expect(r.stops.map((s) => s.title), [
      'Catedral: donde estuvo la Torre Turpiana',
      'Camino del Sacromonte',
      'Abadía del Sacromonte',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
  });

  test('el Albaicín alto: cuatro tradiciones de Afán, con tres fuentes', () {
    final r = loadRealRoute('noches-del-albaicin', 'granada');
    expect(r.title, 'Noches del Albaicín');
    expect(r.stops.map((s) => s.title), [
      'El Arco de las Monjas',
      'El Palacio de la Sultana',
      'El Aljibe de la Vieja',
      'La Cruz de la Rauda',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3']);
  });

  test('Cruces y Corpus: del barrio de la Virgen al Zacatín, con seis fuentes', () {
    final r = loadRealRoute('cruces-y-corpus', 'granada');
    expect(r.title, 'Cruces y Corpus');
    expect(r.stops.map((s) => s.title), [
      'La cruz del patio',
      'El baile',
      'Las Carocas',
      'La tarasca',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4', 'F5', 'F6']);
  });

  test('Crónica negra de Granada: de la casa de Mariana Pineda a la cruz, con cinco fuentes', () {
    final r = loadRealRoute('mariana-pineda', 'granada');
    expect(r.title, 'Crónica negra');
    expect(r.stops.map((s) => s.title), [
      'La casa de la calle Águila',
      'Las Recogidas',
      'La cárcel Baja',
      'Por la calle Elvira',
      'La cruz de 1840',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4', 'F5']);
  });

  test('Irving y los viajeros: Darro arriba hasta la fuente, que es opcional', () {
    final r = loadRealRoute('irving', 'granada');
    expect(r.title, 'Irving y los viajeros');
    expect(r.stops.map((s) => s.title), [
      'Donde el Darro se esconde',
      'El río que arrastra oro',
      'El balcón de Irving',
      'La fuente de las lágrimas',
    ]);
    expect([for (final s in r.stops) s.optional], [false, false, false, true]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4', 'F5']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, {
      'Ángel Ganivet',
      'Théophile Gautier',
      'Voz de copla',
      'Washington Irving',
      'Un aguador',
    });
  });

  test('El agua del Albaicín: de Fajalauza a San José, cuesta abajo, con cuatro fuentes', () {
    final r = loadRealRoute('agua-del-albaicin', 'granada');
    expect(r.title, 'El agua del Albaicín');
    expect(r.stops.map((s) => s.title), [
      'La puerta del agua',
      'El agua de la noche',
      'El aljibe viejo',
      'El aljibe de los morabitos',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, {'Un escribano', 'Luis del Mármol'});
  });

  test('Guardianes del agua: tres pistas del Salvador al aljibe del Rey', () {
    final r = loadRealRoute('guardianes-del-agua', 'granada');
    expect(r.title, 'Guardianes del agua');
    expect(r.stops.map((s) => s.title), [
      'Pista 1: el aljibe de la plaza',
      'Pista 2: calles con nombre de aljibe',
      'Pista 3: el aljibe gigante',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F2', 'F3', 'F4']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('Seda, cintas y barro: de la Alcaicería a Fajalauza, con siete fuentes', () {
    final r = loadRealRoute('sedas-y-cintas', 'granada');
    expect(r.title, 'Seda, cintas y barro');
    expect(r.stops.map((s) => s.title), [
      'El mercado de la seda',
      'La casa del contraste',
      'Los telares del diablo',
      'El barro de Fajalauza',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4', 'F5', 'F6', 'F7']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, {
      'El Granadino',
      'Un escribano',
      'Washington Irving',
      'Una vecina',
      'Un vecino',
    });
  });

  test('De Iliberri a Garnata: cinco paradas cuesta abajo y sin personajes', () {
    final r = loadRealRoute('iliberri-garnata', 'granada');
    expect(r.title, 'De Iliberri a Garnata');
    expect(r.stops.map((s) => s.title), [
      'La puerta Nueva',
      'El foro enterrado',
      'El gallo de viento',
      'La puerta de la bandera',
      'La puerta de Elvira',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('Mezquita, baño y casa: tres capas de la ciudad musulmana', () {
    final r = loadRealRoute('mezquita-bano-y-casa', 'granada');
    expect(r.title, 'Mezquita, baño y casa');
    expect(r.stops.map((s) => s.title), [
      'La mezquita escondida',
      'El baño del Nogal',
      'Una casa hacia dentro',
    ]);
    expect(r.stops.any((s) => s.optional), isFalse);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('Después de 1492: del Hospital Real a la Chancillería, sin personajes', () {
    final r = loadRealRoute('despues-de-1492', 'granada');
    expect(r.title, 'Después de 1492');
    expect(r.stops.map((s) => s.title), [
      'El hospital del osario',
      'La catedral a medio hacer',
      'Cinco cajas de plomo',
      'El león del tribunal',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('Pregones del cerro: la feria de San Miguel, con sus vendedores', () {
    final r = loadRealRoute('pregones-del-cerro', 'granada');
    expect(r.title, 'Pregones del cerro');
    expect(r.stops.map((s) => s.title), [
      'La placeta de abajo',
      'La cuesta de los chumbos',
      'El santo de barro',
      'Los pregones',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, {
      'El mayordomo',
      'El municipal',
      'Un mozo',
      'Juan Antonio',
      'Otro frutero',
      'Otro más',
      'El de las nueces',
      'El de los bollos',
      'Los aguadores',
    });
  });

  test('Versos en las paredes: cuatro paredes que dicen lo mismo', () {
    final r = loadRealRoute('versos-en-las-paredes', 'granada');
    expect(r.title, 'Versos en las paredes');
    expect(r.stops.map((s) => s.title), [
      'La puerta que habla',
      'La casa de los Girones',
      'El cuarto del silencio',
      'El alcázar del río',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('Lo que ya no está en Granada: lo que Lafuente no encontró en 1843', () {
    final r = loadRealRoute('lo-que-falta', 'granada');
    expect(r.title, 'Lo que ya no está');
    expect(r.stops.map((s) => s.title), [
      'Dos puertas sin puerta',
      'Una plaza hecha de conventos',
      'La fuente que se llevó el río',
      'La tumba vacía',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('La Granada de Lorca: hacia atrás, de la Huerta a su primer libro', () {
    final r = loadRealRoute('granada-de-lorca', 'granada');
    expect(r.title, 'La Granada de Lorca');
    expect(r.stops.map((s) => s.title), [
      'La Huerta de San Vicente',
      'El Rinconcillo',
      'Las dos caras del Albayzín',
      'La ciudad que suena',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2', 'F3', 'F4', 'F5']);
    final speakers = {
      for (final s in r.stops)
        for (final seg in s.segments)
          for (var i = 0; i < seg.paragraphs.length; i++) seg.speakerOf(i),
    }..remove(null);
    expect(speakers, isEmpty);
  });

  test('misión en la Puerta de la Justicia: tres pistas en el mismo sitio', () {
    final r = loadRealRoute('mision-mano-y-llave', 'granada');
    expect(r.title, 'Misión: la mano y la llave');
    expect(r.stops.map((s) => s.title), [
      'Pista 1: la mano del arco',
      'Pista 2: la llave escondida',
      'Pista 3: el guardián dormido',
    ]);
    expect(r.sources.map((s) => s.id), ['F1', 'F2']);
  });

  group('todas las rutas con guiones', () {
    final routes = <(String, String)>[
      for (final dir in Directory('../content/cities').listSync().whereType<Directory>())
        if (File('${dir.path}/city.json') case final file when file.existsSync())
          for (final r in (jsonDecode(file.readAsStringSync()) as Map)['routes'] as List)
            if ((r as Map)['scripts'] case final String key)
              (dir.uri.pathSegments.where((s) => s.isNotEmpty).last, key),
    ];
    final keys = [for (final (_, key) in routes) key];

    test('hay al menos una', () => expect(keys, containsAll(['pilot-r1', 'mano-y-llave'])));

    test('cada indicación de sonido va en su propia línea, entre líneas en blanco', () {
      for (final (city, key) in routes) {
        final dir = Directory('../content/cities/$city/$key');
        for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.md'))) {
          final lines = f.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            if (!lines[i].startsWith(RegExp('🎵|🔊'))) continue;
            final where = '${f.path}:${i + 1}';
            expect(
              lines[i],
              matches(RegExp(r'^(🎵 \*\*Música|🔊 \*\*(Ambiente|Efecto)):\*\* ')),
              reason: where,
            );
            expect(lines[i - 1], isEmpty, reason: where);
            expect(lines[i + 1], isEmpty, reason: where);
          }
        }
      }
    });

    for (final (city, key) in routes) {
      test('$city/$key', () {
        final r = loadRealRoute(key, city);
        expect(r.title, isNotEmpty);
        expect(r.stops, isNotEmpty);
        expect(r.sources, isNotEmpty);
        final ids = <String>{};
        for (final stop in [r.intro, ...r.stops]) {
          expect(stop.id, startsWith('$key/'));
          expect(ids.add(stop.id), isTrue, reason: stop.id);
          expect(stop.segments, isNotEmpty, reason: stop.id);
          expect(stop.duration, greaterThan(Duration.zero), reason: stop.id);
          for (final s in stop.segments) {
            expect(s.paragraphs, isNotEmpty, reason: '${stop.id} ${s.id}');
            for (final p in s.paragraphs) {
              expect(p, isNot(contains('[')), reason: '${stop.id} ${s.id}: $p');
              expect(p, isNot(contains('*')), reason: '${stop.id} ${s.id}: $p');
              expect(p, isNot(contains(RegExp('🎵|🔊'))), reason: '${stop.id} ${s.id}: $p');
            }
          }
        }
        final sourceIds = {for (final s in r.sources) s.id};
        for (final stop in [r.intro, ...r.stops]) {
          for (final s in stop.segments) {
            for (final f in s.sourceIds) {
              expect(sourceIds, contains(f), reason: '${stop.id} ${s.id} cita $f');
            }
          }
        }
      });
    }
  });
}
