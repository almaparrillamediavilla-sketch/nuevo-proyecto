import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/content/catalog.dart';
import '../../core/content/photos.dart';
import '../../core/ui/cover.dart';
import '../../core/ui/pop.dart';
import '../../core/ui/stamp.dart' show stableHash;
import '../../core/ui/theme.dart';

/// Rutas de la ciudad con foto, una por temática y en el orden del catálogo,
/// para la portada; después, las demás.
List<(RouteEntry, Photo)> cityPhotos(AppState state, City city) {
  final first = <(RouteEntry, Photo)>[];
  final rest = <(RouteEntry, Photo)>[];
  final seen = <String>{};
  for (final t in state.catalog.topics) {
    for (final r in city.routesOf(t)) {
      final photo = state.photos[r.cover];
      if (photo == null) continue;
      (seen.add(t.id) ? first : rest).add((r, photo));
    }
  }
  return [...first, ...rest];
}

/// Portada de la ciudad: tres fotos reales de sus rutas recortadas con
/// formas orgánicas, con el color de su temática, y el nombre en grande.
class CityHero extends StatelessWidget {
  const CityHero({super.key, required this.city});

  final City city;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final photos = cityPhotos(state, city).take(3).toList();
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        Widget blob((RouteEntry, Photo) p, BlobKind kind, double size, int seed) => SizedBox.square(
          dimension: size,
          child: PhotoBlob(
            photo: p.$2,
            tint: AppColors.tint(p.$1.topic.color),
            kind: kind,
            seed: seed,
            border: size * 0.035,
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (photos.isNotEmpty)
              SizedBox(
                height: w * 0.80,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (photos.length > 1)
                      Positioned(
                        left: 0,
                        top: w * 0.18,
                        child: blob(photos[1], BlobKind.pebble, w * 0.47, 3),
                      ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: blob(photos[0], BlobKind.flower, w * 0.62, 1),
                    ),
                    if (photos.length > 2)
                      Positioned(
                        right: w * 0.06,
                        top: w * 0.50,
                        child: blob(photos[2], BlobKind.squircle, w * 0.30, 5),
                      ),
                  ],
                ),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(city.name.toUpperCase(), style: posterStyle(64)),
            ),
            const SizedBox(height: 6),
            Text(city.tagline, style: text.bodyMedium),
          ],
        );
      },
    );
  }
}

/// Las temáticas como fichas con foto: se toca una para ver solo sus rutas.
class TopicStrip extends StatelessWidget {
  const TopicStrip({
    super.key,
    required this.city,
    required this.topics,
    required this.selected,
    required this.countOf,
    required this.onSelect,
  });

  final City city;
  final List<Topic> topics;

  /// Temática elegida; `null` es «Todas».
  final String? selected;

  /// Rutas que quedarían con esa temática (`null`, todas).
  final int Function(String? topicId) countOf;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final photos = cityPhotos(state, city);
    // Para cada temática, una foto que no esté ya en la portada si se puede.
    final hero = photos.take(3).map((p) => p.$1.id).toSet();
    Photo? photoOf(Topic t) {
      final own = [
        for (final p in photos)
          if (p.$1.topic.id == t.id) p,
      ];
      return (own.where((p) => !hero.contains(p.$1.id)).firstOrNull ?? own.firstOrNull)?.$2;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TopicTile(
            label: 'Todas',
            count: countOf(null),
            selected: selected == null,
            onTap: () => onSelect(null),
            art: _CountBlob(count: city.routes.length),
          ),
          for (final t in topics)
            _TopicTile(
              label: t.name,
              count: countOf(t.id),
              selected: selected == t.id,
              onTap: () => onSelect(selected == t.id ? null : t.id),
              art: switch (photoOf(t)) {
                final photo? => PhotoBlob(
                  photo: photo,
                  tint: AppColors.tint(t.color),
                  kind: BlobKind.values[stableHash(t.id) % BlobKind.values.length],
                  seed: stableHash(t.id) % 7,
                  border: 6,
                ),
                null => TopicArt(topic: t, kind: BlobKind.flower, seed: 2),
              },
            ),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    required this.art,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onChosen : context.ink;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label, $count ${count == 1 ? 'ruta' : 'rutas'}',
        excludeSemantics: true,
        child: Material(
          color: selected ? context.chosen : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(color: selected ? context.chosenEdge : Colors.transparent, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: SizedBox(
                width: 100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox.square(dimension: 100, child: art),
                        if (selected)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.papel,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.tinta, width: 1.5),
                              ),
                              child: const Icon(Icons.check, size: 18, color: AppColors.tinta),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        height: 1.15,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count ${count == 1 ? 'RUTA' : 'RUTAS'}',
                      style: monoLabel(color: selected ? fg : context.inkSoft),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Todas»: una flor lila con el número de rutas.
class _CountBlob extends StatelessWidget {
  const _CountBlob({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _OutlinedBlobPainter(color: AppColors.boton),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FittedBox(
          child: Text('$count', style: posterStyle(48).copyWith(color: AppColors.tinta)),
        ),
      ),
    ),
  );
}

class _OutlinedBlobPainter extends CustomPainter {
  _OutlinedBlobPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = blobPath(BlobKind.flower, size, seed: 4);
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.tinta,
      );
  }

  @override
  bool shouldRepaint(_OutlinedBlobPainter old) => old.color != color;
}
