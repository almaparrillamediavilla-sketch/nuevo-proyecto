import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../album.dart';
import '../content/catalog.dart';
import 'pop.dart';
import 'route_seal.dart';
import 'stamp.dart';
import 'theme.dart';

/// Colores del álbum: papel de álbum, tinta de imprenta y lápiz. Son los de
/// un objeto de papel, así que no cambian con el modo oscuro.
abstract final class AlbumColors {
  static const paper = Color(0xFFF4EEE3);
  static const paperShade = Color(0xFFE6DCC8);
  static const ink = Color(0xFF1F1A17);
  static const inkSoft = Color(0xFF6E655B);
  static const graphite = Color(0xFF55524F);
  static const card = Color(0xFFFFFDF8);
  static const backing = Color(0xFFE9EDF0);
  static const cover = Color(0xFFFF7D5E);
  static const coverDeep = Color(0xFFC9533B);

  /// Lila de las etiquetas de los cromos y de los trazos a mano.
  static const pill = Color(0xFFCFC3FF);

  /// Amarillo del sol de la portada.
  static const sun = Color(0xFFFFD45C);
}

/// Giro pequeño y fijo de cada cromo pegado: a mano, nunca recto del todo.
double cromoTilt(int number) => ((stableHash('cromo-$number') % 1000) / 1000 - 0.5) * 0.07;

/// Fibras del papel: puntitos y rayas cortas, siempre en el mismo sitio.
class PaperTexture extends CustomPainter {
  const PaperTexture({this.seed = 7, this.color = AlbumColors.paperShade});

  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final dot = Paint()..color = color.withValues(alpha: 0.55);
    final n = (size.width * size.height / 900).clamp(40, 900).toInt();
    for (var i = 0; i < n; i++) {
      final o = Offset(r.nextDouble() * size.width, r.nextDouble() * size.height);
      if (i.isEven) {
        canvas.drawCircle(o, 0.5 + r.nextDouble() * 0.7, dot);
      } else {
        final a = r.nextDouble() * math.pi;
        final l = 2 + r.nextDouble() * 4;
        canvas.drawLine(o, o + Offset(math.cos(a) * l, math.sin(a) * l), dot..strokeWidth = 0.6);
      }
    }
  }

  @override
  bool shouldRepaint(PaperTexture old) => old.seed != seed || old.color != color;
}

/// Un cromo. En color, con borde blanco, brillo y sombra; a lápiz, en gris
/// sobre cartulina, con rayado; sin conseguir, el hueco impreso del álbum
/// con una estrella y su número.
///
/// Mientras la parada no tiene ilustración, la cara del cromo lleva el
/// motivo de su sello sobre el color de la temática.
class CromoCard extends StatelessWidget {
  const CromoCard({
    super.key,
    required this.number,
    required this.title,
    required this.topic,
    required this.state,
    this.art,
    this.width = 120,
    this.tilt = true,
  });

  CromoCard.of(AlbumSlot slot, {Key? key, double width = 120, bool tilt = true})
    : this(
        key: key,
        number: slot.number,
        title: slot.stop.title,
        topic: slot.topic,
        state: slot.state,
        art: slot.art?.asset,
        width: width,
        tilt: tilt,
      );

  final int number;
  final String title;
  final Topic topic;
  final CromoState state;

  /// Ilustración (recurso de la app), si ya está hecha.
  final String? art;
  final double width;

  /// Pegado un poco torcido, como a mano.
  final bool tilt;

  double get height => width * 1.4;

  @override
  Widget build(BuildContext context) {
    final card = switch (state) {
      CromoState.missing => _Hole(number: number, width: width),
      CromoState.sketch => _Card(
        number: number,
        title: title,
        width: width,
        sketch: true,
        face: _Face(topic: topic, title: title, art: art, sketch: true, number: number),
      ),
      CromoState.color => _Card(
        number: number,
        title: title,
        width: width,
        sketch: false,
        face: _Face(topic: topic, title: title, art: art, sketch: false, number: number),
      ),
    };
    final sized = SizedBox(width: width, height: height, child: card);
    if (!tilt || state == CromoState.missing) return sized;
    return Transform.rotate(angle: cromoTilt(number), child: sized);
  }
}

class _Hole extends StatelessWidget {
  const _Hole({required this.number, required this.width});

  final int number;
  final double width;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedFrame(radius: width * 0.06),
      child: Container(
        decoration: BoxDecoration(
          // Translúcido: se ve el fondo de la página a través.
          color: AlbumColors.paper.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(width * 0.06),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star_rounded,
              size: width * 0.3,
              color: AlbumColors.inkSoft.withValues(alpha: 0.45),
            ),
            Text(
              '$number',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w900,
                fontSize: width * 0.2,
                height: 1.1,
                color: AlbumColors.inkSoft.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedFrame extends CustomPainter {
  const _DashedFrame({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AlbumColors.inkSoft.withValues(alpha: 0.7);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedFrame old) => old.radius != radius;
}

class _Card extends StatelessWidget {
  const _Card({
    required this.number,
    required this.title,
    required this.width,
    required this.sketch,
    required this.face,
  });

  final int number;
  final String title;
  final double width;
  final bool sketch;
  final Widget face;

  @override
  Widget build(BuildContext context) {
    final edge = width * 0.05;
    final r = width * 0.06;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sketch ? AlbumColors.card : Colors.white,
        borderRadius: BorderRadius.circular(r),
        border: sketch ? Border.all(color: AlbumColors.graphite.withValues(alpha: 0.35)) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: sketch ? 0.12 : 0.28),
            blurRadius: sketch ? 3 : 6,
            offset: Offset(1, sketch ? 1.5 : 3),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(edge),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r * 0.6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              face,
              Positioned(
                left: width * 0.04,
                right: width * 0.04,
                bottom: width * 0.04,
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.06,
                      vertical: width * 0.025,
                    ),
                    decoration: BoxDecoration(
                      color: sketch ? Colors.white : AlbumColors.pill,
                      borderRadius: BorderRadius.circular(width),
                      border: Border.all(
                        color: sketch ? AlbumColors.graphite.withValues(alpha: 0.5) : Colors.white,
                        width: math.max(1, width * 0.012),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontWeight: FontWeight.w700,
                        fontSize: math.max(7.5, width * 0.08),
                        height: 1.05,
                        color: sketch ? AlbumColors.graphite : AlbumColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: width * 0.04,
                top: width * 0.04,
                child: Container(
                  width: width * 0.22,
                  height: width * 0.22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sketch ? AlbumColors.card : Colors.white,
                    border: Border.all(
                      color: sketch ? AlbumColors.graphite : AlbumColors.ink,
                      width: 1.2,
                    ),
                  ),
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Text(
                        '$number',
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontWeight: FontWeight.w900,
                          fontSize: width * 0.12,
                          height: 1,
                          color: sketch ? AlbumColors.graphite : AlbumColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (!sketch)
                // Brillo de cromo.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.28),
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.12),
                        ],
                        stops: const [0, 0.35, 0.7, 1],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La cara del cromo: la ilustración o, si aún no está hecha, el motivo de
/// su sello sobre el color de la temática con una trama de puntos. A lápiz,
/// en gris y rayada.
class _Face extends StatelessWidget {
  const _Face({
    required this.topic,
    required this.title,
    required this.art,
    required this.sketch,
    required this.number,
  });

  final Topic topic;
  final String title;
  final String? art;
  final bool sketch;
  final int number;

  static const _grey = ColorFilter.matrix([
    0.33, 0.59, 0.11, 0, 0, //
    0.33, 0.59, 0.11, 0, 0, //
    0.33, 0.59, 0.11, 0, 0, //
    0, 0, 0, 0.75, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.tint(topic.color);
    final ink = stampInk(topic.color);
    final motif = stampMotif(title, topic.id);
    Widget face;
    if (art case final asset?) {
      face = Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(tint, ink, motif),
      );
      if (sketch) face = ColorFiltered(colorFilter: _grey, child: face);
    } else {
      face = _placeholder(tint, ink, motif);
    }
    if (!sketch) return face;
    return Stack(
      fit: StackFit.expand,
      children: [
        face,
        CustomPaint(painter: _Hatching(seed: number)),
      ],
    );
  }

  Widget _placeholder(Color tint, Color ink, IconData motif) => LayoutBuilder(
    builder: (context, box) => DecoratedBox(
      decoration: BoxDecoration(color: sketch ? AlbumColors.card : tint),
      child: CustomPaint(
        painter: _Halftone(color: sketch ? AlbumColors.graphite : ink, seed: number, light: sketch),
        child: Align(
          alignment: const Alignment(0, -0.25),
          child: Icon(
            motif,
            size: box.maxWidth * 0.5,
            color: sketch ? AlbumColors.graphite.withValues(alpha: 0.7) : ink,
          ),
        ),
      ),
    ),
  );
}

/// Trama de puntos de imprenta, más densa abajo.
class _Halftone extends CustomPainter {
  const _Halftone({required this.color, required this.seed, this.light = false});

  final Color color;
  final int seed;
  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / 11;
    final paint = Paint()..color = color.withValues(alpha: light ? 0.12 : 0.22);
    final shift = (seed % 3) * step / 3;
    var row = 0;
    for (var y = step / 2; y < size.height; y += step, row++) {
      final t = y / size.height;
      for (var x = step / 2 + (row.isOdd ? step / 2 : 0); x < size.width; x += step) {
        canvas.drawCircle(Offset(x + shift, y), step * (0.08 + 0.22 * t), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Halftone old) => old.color != color || old.seed != seed;
}

/// Rayado de lápiz en diagonal, irregular.
class _Hatching extends CustomPainter {
  const _Hatching({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final paint = Paint()
      ..color = AlbumColors.graphite.withValues(alpha: 0.16)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (var x = -size.height; x < size.width; x += 5 + r.nextDouble() * 3) {
      final jitter = r.nextDouble() * 6;
      canvas.drawLine(
        Offset(x + jitter, size.height),
        Offset(x + size.height * 0.8 + jitter, size.height * 0.2 * r.nextDouble()),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Hatching old) => old.seed != seed;
}

/// Una pegatina troquelada: borde blanco, sombra y brillo. Las de temática
/// son redondas; las de nivel, cuadradas con las esquinas redondas; las de
/// los sitios con varias historias, como un sello de correos, con su borde
/// dentado. Sin conseguir, su silueta discontinua en la hoja de pegatinas.
class StickerArt extends StatelessWidget {
  const StickerArt({super.key, required this.sticker, this.size = 88});

  final AlbumSticker sticker;
  final double size;

  @override
  Widget build(BuildContext context) {
    final round = sticker.topic != null;
    final stamp = sticker.place != null;
    Widget inner;
    if (sticker.art case final asset?) {
      inner = Image.asset(asset, fit: BoxFit.cover);
    } else if (sticker.topic case final topic?) {
      inner = TopicArt(topic: topic, clip: false);
    } else if (sticker.place case final place?) {
      final topic = place.slots.first.topic;
      inner = ColoredBox(
        color: AppColors.tint(topic.color),
        child: CustomPaint(
          painter: _Halftone(color: stampInk(topic.color), seed: place.slots.length),
          child: Center(
            child: Icon(
              stampMotif(place.name, topic.id),
              size: size * 0.42,
              color: AlbumColors.ink,
            ),
          ),
        ),
      );
    } else {
      inner = ColoredBox(
        color: levelLook(sticker.level!).$2,
        child: Center(
          child: Icon(levelLook(sticker.level!).$1, size: size * 0.42, color: AlbumColors.ink),
        ),
      );
    }
    final ShapeBorder shape = round
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(stamp ? 2 : size * 0.24));
    if (!sticker.earned) {
      return SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _DashedShape(round: round, radius: stamp ? 2 : size * 0.24),
          child: Opacity(
            opacity: 0.22,
            child: Padding(
              padding: EdgeInsets.all(size * 0.1),
              child: ClipPath(
                clipper: ShapeBorderClipper(shape: shape),
                child: inner,
              ),
            ),
          ),
        ),
      );
    }
    final gloss = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0)],
          stops: const [0, 0.45],
        ),
      ),
    );
    if (stamp) {
      return SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _PerforatedPaper(),
          child: Padding(
            padding: EdgeInsets.all(size * 0.11),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: AlbumColors.ink.withValues(alpha: 0.6), width: 1),
              ),
              child: ClipRect(
                child: Stack(fit: StackFit.expand, children: [inner, gloss]),
              ),
            ),
          ),
        ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: shape,
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 5,
              offset: const Offset(1, 2.5),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(size * 0.06),
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: Stack(fit: StackFit.expand, children: [inner, gloss]),
          ),
        ),
      ),
    );
  }
}

/// El papel de un sello de correos: blanco, con el borde dentado y sombra.
class _PerforatedPaper extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final step = size.width / 9;
    final holes = Path();
    for (var x = rect.left; x <= rect.right + 0.1; x += step) {
      holes
        ..addOval(Rect.fromCircle(center: Offset(x, rect.top), radius: step * 0.3))
        ..addOval(Rect.fromCircle(center: Offset(x, rect.bottom), radius: step * 0.3));
    }
    for (var y = rect.top; y <= rect.bottom + 0.1; y += step) {
      holes
        ..addOval(Rect.fromCircle(center: Offset(rect.left, y), radius: step * 0.3))
        ..addOval(Rect.fromCircle(center: Offset(rect.right, y), radius: step * 0.3));
    }
    final paper = Path.combine(PathOperation.difference, Path()..addRect(rect), holes);
    canvas.drawShadow(paper, Colors.black, 3, false);
    canvas.drawPath(paper, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PerforatedPaper old) => false;
}

/// La marca de lo nuevo: una etiqueta coral, un poco torcida.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key, this.label = 'NUEVO', this.size = 11});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: 0.18,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: size * 0.6, vertical: size * 0.25),
      decoration: BoxDecoration(
        color: AppColors.coral,
        borderRadius: BorderRadius.circular(size),
        border: Border.all(color: AlbumColors.ink, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 3,
            offset: const Offset(1, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontWeight: FontWeight.w900,
          fontSize: size,
          height: 1.1,
          letterSpacing: 0.5,
          color: AlbumColors.ink,
        ),
      ),
    ),
  );
}

class _DashedShape extends CustomPainter {
  const _DashedShape({required this.round, required this.radius});

  final bool round;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = round
        ? (Path()..addOval(rect.deflate(1)))
        : (Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius))));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AlbumColors.inkSoft.withValues(alpha: 0.6);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedShape old) => old.round != round || old.radius != radius;
}

/// Lo que dice un cromo de sí mismo, para lectores de pantalla.
String cromoLabel(AlbumSlot s) => switch (s.state) {
  CromoState.color => 'Cromo ${s.number}, ${s.stop.title}: en color${s.isNew ? ', nuevo' : ''}',
  CromoState.sketch => 'Cromo ${s.number}, ${s.stop.title}: a lápiz${s.isNew ? ', nuevo' : ''}',
  CromoState.missing => 'Cromo ${s.number}, ${s.stop.title}: sin conseguir',
};
