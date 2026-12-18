import 'package:flutter_test/flutter_test.dart';
import 'package:ruta_app/core/album.dart';
import 'package:ruta_app/core/collection.dart';
import 'package:ruta_app/core/content/album_art.dart';
import 'package:ruta_app/core/services/storage.dart';

import 'catalog_test.dart' show loadRealCatalog;
import 'content_test.dart' show loadRealRoute;

void main() {
  final catalog = loadRealCatalog();
  final routes = [for (final e in catalog.playable) (e, loadRealRoute(e.scripts!))];
  final t0 = DateTime(2026, 12, 6, 18);

  CityAlbum album(
    Map<String, DateTime> stamps, {
    Map<String, DateTime> cromos = const {},
    AlbumArt art = AlbumArt.empty,
  }) => CityAlbum.of(
    PassportCollection.of(catalog: catalog, routes: routes, stamps: stamps).cityOf('cordoba')!,
    cromos: cromos,
    art: art,
  );

  test('una página por ruta y un cromo por parada, numerados de corrido', () {
    final a = album({});
    expect(a.pages, hasLength(routes.length));
    final stops = routes.fold<int>(0, (n, r) => n + r.$2.stops.length);
    expect(a.total, stops);
    expect([for (final s in a.slots) s.number], [for (var i = 1; i <= stops; i++) i]);
    expect(a.pages.first.number, 2, reason: 'la 1 es la portada');
    expect(a.slots.every((s) => s.state == CromoState.missing), isTrue);
    expect(a.illustrated, 0);
  });

  test('escuchada desde otro sitio, a lápiz; escuchada allí, en color', () {
    final game = album({}).pageOf('cor.exp.mision-malmuerta')!;
    final [first, second, ...] = game.slots;
    final a = album(
      {first.stop.id: t0, second.stop.id: t0},
      cromos: {first.stop.id: t0.add(const Duration(minutes: 5))},
    );
    final page = a.pageOf('cor.exp.mision-malmuerta')!;
    expect(page.slots[0].state, CromoState.color);
    expect(page.slots[0].at, t0.add(const Duration(minutes: 5)));
    expect(page.slots[1].state, CromoState.sketch);
    expect(page.slots[1].at, t0);
    expect(page.colored, 1);
    expect(page.sketched, 1);
    expect(page.full, isFalse);
    expect(a.colored, 1);
    expect(a.pasted, 2);
  });

  test('pegatinas: una por temática y una por nivel, que se ganan sin ir a ningún sitio', () {
    final none = album({});
    final topics = {for (final (e, _) in routes) e.topic.id};
    expect(none.stickers, hasLength(topics.length + passportLevels.length - 1));
    expect(none.earnedStickers, 0);

    final game = routes.firstWhere((r) => r.$1.id == 'cor.exp.mision-malmuerta');
    final a = album({for (final s in game.$2.mainStops) s.id: t0});
    final topic = a.stickers.firstWhere((s) => s.id == 'topic:${game.$1.topic.id}');
    expect(topic.earned, isTrue, reason: 'ruta completa de su temática');
    expect(a.stickers.firstWhere((s) => s.id == 'level:1').earned, isTrue);
    expect(a.stickers.firstWhere((s) => s.id == 'level:5').earned, isFalse);
  });

  test('las ilustraciones salen de album.json; la que falta, se dibuja', () {
    final ids = [for (final s in album({}).pageOf('cor.exp.mision-malmuerta')!.slots) s.stop.id];
    final art = AlbumArt.parse(
      {
        'made': 'Google Flow',
        'cromos': [
          {'stop': ids.first, 'file': 'mm-01.webp'},
        ],
        'stickers': [
          {'id': 'level:1', 'file': 'nivel-1.webp'},
        ],
      },
      dir: 'assets/content/album',
      city: 'cordoba',
    );
    final a = album({}, art: art);
    final page = a.pageOf('cor.exp.mision-malmuerta')!;
    expect(page.slots.first.art?.asset, 'assets/content/album/cordoba--mm-01.webp');
    expect(page.slots.first.art?.made, 'Google Flow');
    expect(page.slots[1].art, isNull);
    expect(a.illustrated, 1);
    expect(
      a.stickers.firstWhere((s) => s.id == 'level:1').art,
      'assets/content/album/cordoba--nivel-1.webp',
    );
    expect(
      () => AlbumArt.parse(
        {
          'cromos': [
            {'stop': ids.first, 'file': 'a.webp'},
            {'stop': ids.first, 'file': 'b.webp'},
          ],
        },
        dir: 'd',
        city: 'c',
      ),
      throwsFormatException,
    );
  });

  test('el cromo guarda la primera fecha en que se consiguió', () async {
    final storage = MemoryStorage();
    await storage.addCromo('r/01', t0);
    await storage.addCromo('r/01', t0.add(const Duration(days: 3)));
    expect(await storage.loadCromos(), {'r/01': t0});
  });
}
