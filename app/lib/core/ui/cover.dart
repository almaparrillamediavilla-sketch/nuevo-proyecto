import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../content/catalog.dart';
import '../content/photos.dart';
import 'pop.dart';
import 'theme.dart';

/// Portada de una ruta: su foto recortada con la forma orgánica y un borde
/// del color de la temática. Sin foto, el dibujo de la temática.
class RouteCover extends StatelessWidget {
  const RouteCover({
    super.key,
    required this.entry,
    this.kind = BlobKind.squircle,
    this.seed = 0,
    this.border = 9,
  });

  final RouteEntry entry;
  final BlobKind kind;
  final int seed;

  /// Grosor del borde de color alrededor de la foto.
  final double border;

  @override
  Widget build(BuildContext context) {
    final photo = AppScope.of(context).photos[entry.cover];
    if (photo == null) return TopicArt(topic: entry.topic, kind: kind, seed: seed);
    return PhotoBlob(
      photo: photo,
      tint: AppColors.tint(entry.topic.color),
      kind: kind,
      seed: seed,
      border: border,
    );
  }
}

/// Foto recortada con una forma orgánica, sobre la misma forma rellena de
/// [tint] con un filo negro: el color queda como un marco.
class PhotoBlob extends StatelessWidget {
  const PhotoBlob({
    super.key,
    required this.photo,
    required this.tint,
    this.kind = BlobKind.squircle,
    this.seed = 0,
    this.border = 9,
  });

  final Photo photo;
  final Color tint;
  final BlobKind kind;
  final int seed;
  final double border;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Foto: ${photo.title}',
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _BlobFrame(kind: kind, seed: seed, tint: tint),
          ),
          Padding(
            padding: EdgeInsets.all(border),
            child: ClipPath(
              clipper: BlobClipper(kind, seed: seed),
              child: Image.asset(
                photo.asset,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => ColoredBox(color: tint),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlobFrame extends CustomPainter {
  _BlobFrame({required this.kind, required this.seed, required this.tint});

  final BlobKind kind;
  final int seed;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final path = blobPath(kind, size, seed: seed);
    canvas.drawPath(path, Paint()..color = tint);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.tinta,
    );
  }

  @override
  bool shouldRepaint(_BlobFrame old) => old.kind != kind || old.seed != seed || old.tint != tint;
}

/// Crédito de una foto en letra pequeña (lo pide su licencia).
class PhotoCredit extends StatelessWidget {
  const PhotoCredit({super.key, required this.entry});

  final RouteEntry entry;

  @override
  Widget build(BuildContext context) {
    final photo = AppScope.of(context).photos[entry.cover];
    if (photo == null) return const SizedBox.shrink();
    return Text(
      'Foto: ${photo.credit}',
      style: monoLabel(size: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}
