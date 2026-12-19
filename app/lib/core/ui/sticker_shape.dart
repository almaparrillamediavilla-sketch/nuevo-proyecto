import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../album.dart';
import 'cromo.dart' show AlbumColors;
import 'finish.dart';

/// El contorno de una pegatina con forma ([StickerShape]) dentro de [r].
/// El troquel no tiene contorno fijo: sale de la silueta del dibujo
/// ([DieCutSticker]); aquí es un círculo, para cuando aún no hay dibujo.
Path stickerPath(StickerShape shape, Rect r) {
  final c = r.center;
  Path polar(double Function(double t) radius, {int steps = 180}) {
    final p = Path();
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * math.pi;
      final k = radius(t);
      final x = c.dx + r.width / 2 * k * math.sin(t);
      final y = c.dy - r.height / 2 * k * math.cos(t);
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p..close();
  }

  switch (shape) {
    case StickerShape.circle || StickerShape.dieCut:
      return Path()..addOval(r);
    case StickerShape.rosette:
      return polar((t) => 0.87 + 0.13 * math.cos(7 * t).abs());
    case StickerShape.burst:
      const points = 14;
      final p = Path();
      for (var i = 0; i < points * 2; i++) {
        final t = i * math.pi / points;
        final k = i.isEven ? 1.0 : 0.8;
        final o = Offset(
          c.dx + r.width / 2 * k * math.sin(t),
          c.dy - r.height / 2 * k * math.cos(t),
        );
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p..close();
    case StickerShape.blob:
      return polar(
        (t) =>
            0.88 +
            0.06 * math.sin(3 * t + 0.6) +
            0.04 * math.cos(5 * t + 1.3) +
            0.02 * math.sin(2 * t),
      );
    case StickerShape.shield:
      final s = Rect.fromCenter(center: c, width: r.width * 0.88, height: r.height);
      final w = s.width, h = s.height;
      return Path()
        ..moveTo(s.left, s.top + h * 0.1)
        ..quadraticBezierTo(s.left + w * 0.28, s.top + h * 0.1, c.dx, s.top)
        ..quadraticBezierTo(s.right - w * 0.28, s.top + h * 0.1, s.right, s.top + h * 0.1)
        ..lineTo(s.right, s.top + h * 0.5)
        ..cubicTo(s.right, s.top + h * 0.78, c.dx + w * 0.24, s.bottom - h * 0.07, c.dx, s.bottom)
        ..cubicTo(
          c.dx - w * 0.24,
          s.bottom - h * 0.07,
          s.left,
          s.top + h * 0.78,
          s.left,
          s.top + h * 0.5,
        )
        ..close();
    case StickerShape.arch:
      final s = Rect.fromCenter(center: c, width: r.width * 0.8, height: r.height);
      final k = s.width * 0.08;
      return Path()
        ..moveTo(s.left + k, s.bottom)
        ..quadraticBezierTo(s.left, s.bottom, s.left, s.bottom - k)
        ..lineTo(s.left, s.top + s.width / 2)
        ..arcTo(Rect.fromLTWH(s.left, s.top, s.width, s.width), math.pi, math.pi, false)
        ..lineTo(s.right, s.bottom - k)
        ..quadraticBezierTo(s.right, s.bottom, s.right - k, s.bottom)
        ..close();
    case StickerShape.heart:
      Offset at(double x, double y) => Offset(r.left + r.width * x, r.top + r.height * y);
      final start = at(0.5, 0.95);
      final p = Path()..moveTo(start.dx, start.dy);
      void curve(List<double> v) {
        final a = at(v[0], v[1]), b = at(v[2], v[3]), e = at(v[4], v[5]);
        p.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
      }

      curve([0.14, 0.72, -0.03, 0.46, 0.06, 0.24]);
      curve([0.14, 0.05, 0.41, 0.03, 0.5, 0.22]);
      curve([0.59, 0.03, 0.86, 0.05, 0.94, 0.24]);
      curve([1.03, 0.46, 0.86, 0.72, 0.5, 0.95]);
      return p..close();
  }
}

/// Un [ShapeBorder] con la forma de una pegatina, para recortar y dar
/// sombra con las piezas de siempre.
class StickerBorder extends ShapeBorder {
  const StickerBorder(this.shape);

  final StickerShape shape;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => stickerPath(shape, rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => stickerPath(shape, rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) => other is StickerBorder && other.shape == shape;

  @override
  int get hashCode => shape.hashCode;
}

/// Una pegatina troquelada: el dibujo (un recorte con transparencia) con un
/// borde blanco que sigue su silueta, o de lámina si el acabado es de plata,
/// oro u holográfico, su sombra y el acabado solo dentro de la silueta.
class DieCutSticker extends StatefulWidget {
  const DieCutSticker({
    super.key,
    required this.asset,
    required this.size,
    required this.earned,
    this.finish = Finish.shine,
    this.light = 0,
    this.seed = 0,
    this.fallback,
  });

  final String asset;
  final double size;
  final bool earned;
  final Finish finish;
  final double light;
  final int seed;

  /// Lo que se ve si el dibujo no se puede cargar.
  final Widget? fallback;

  @override
  State<DieCutSticker> createState() => _DieCutStickerState();
}

class _DieCutStickerState extends State<DieCutSticker> {
  ImageStream? _stream;
  ImageInfo? _info;
  bool _failed = false;

  late final _listener = ImageStreamListener(
    (info, _) {
      if (!mounted) return info.dispose();
      setState(() {
        _info?.dispose();
        _info = info;
      });
    },
    onError: (_, _) {
      if (mounted) setState(() => _failed = true);
    },
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(DieCutSticker old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) _resolve();
  }

  void _resolve() {
    final stream = AssetImage(widget.asset).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _failed = false;
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _info?.image;
    return SizedBox.square(
      dimension: widget.size,
      child: _failed
          ? widget.fallback
          : image == null
          ? null
          : CustomPaint(
              painter: _DieCutPainter(
                image: image,
                earned: widget.earned,
                finish: widget.finish,
                light: widget.light,
                seed: widget.seed,
              ),
            ),
    );
  }
}

class _DieCutPainter extends CustomPainter {
  const _DieCutPainter({
    required this.image,
    required this.earned,
    required this.finish,
    required this.light,
    required this.seed,
  });

  final ui.Image image;
  final bool earned;
  final Finish finish;
  final double light;
  final int seed;

  /// Pinta la silueta del dibujo de un solo [color], engordada [grow] con
  /// los bordes redondos: dilata, difumina y vuelve a cortar.
  static Paint silhouette(
    Color color, {
    required double grow,
    double opacity = 1,
    double soft = 0,
    BlendMode blend = BlendMode.srcOver,
  }) {
    ui.ImageFilter filter = ui.ImageFilter.compose(
      outer: ColorFilter.matrix(<double>[
        0, 0, 0, 0, color.r * 255, //
        0, 0, 0, 0, color.g * 255,
        0, 0, 0, 0, color.b * 255,
        0, 0, 0, 8, -2.4 * 255,
      ]),
      inner: ui.ImageFilter.compose(
        outer: ui.ImageFilter.blur(sigmaX: grow * 0.45, sigmaY: grow * 0.45),
        inner: ui.ImageFilter.dilate(radiusX: grow * 0.75, radiusY: grow * 0.75),
      ),
    );
    if (opacity < 1) {
      filter = ui.ImageFilter.compose(
        outer: ColorFilter.matrix(<double>[
          1, 0, 0, 0, 0, //
          0, 1, 0, 0, 0,
          0, 0, 1, 0, 0,
          0, 0, 0, opacity, 0,
        ]),
        inner: filter,
      );
    }
    if (soft > 0) {
      filter = ui.ImageFilter.compose(
        outer: ui.ImageFilter.blur(sigmaX: soft, sigmaY: soft),
        inner: filter,
      );
    }
    return Paint()
      ..imageFilter = filter
      ..blendMode = blend
      ..filterQuality = FilterQuality.medium;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.shortestSide * 0.05;
    final bounds = (Offset.zero & size).inflate(edge);
    final box = (Offset.zero & size).deflate(edge * 1.4);
    final src = Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.contain, src.size, box.size);
    final dst = Alignment.center.inscribe(fitted.destination, box);
    final plain = Paint()..filterQuality = FilterQuality.medium;

    if (!earned) {
      // El hueco: la silueta impresa en gris y el dibujo, muy flojo.
      canvas.drawImageRect(
        image,
        src,
        dst,
        silhouette(AlbumColors.inkSoft, grow: edge, opacity: 0.12),
      );
      canvas.saveLayer(bounds, Paint()..color = const Color.fromRGBO(0, 0, 0, 0.22));
      canvas.drawImageRect(image, src, dst, plain);
      canvas.restore();
      return;
    }

    // Sombra, un poco desplazada y suave.
    canvas.save();
    canvas.translate(size.shortestSide * 0.012, size.shortestSide * 0.028);
    canvas.drawImageRect(
      image,
      src,
      dst,
      silhouette(Colors.black, grow: edge, opacity: 0.28, soft: edge * 0.5),
    );
    canvas.restore();

    canvas.saveLayer(bounds, Paint());
    final foil = finishEdge(finish, light);
    if (foil == null) {
      canvas.drawImageRect(image, src, dst, silhouette(Colors.white, grow: edge));
    } else {
      canvas.saveLayer(bounds, Paint());
      canvas.drawImageRect(image, src, dst, silhouette(Colors.white, grow: edge));
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = foil.createShader(Offset.zero & size)
          ..blendMode = BlendMode.srcIn,
      );
      canvas.restore();
    }
    canvas.drawImageRect(image, src, dst, plain);
    FinishPainter(finish: finish, light: light, seed: seed).paint(canvas, size);
    // Lo que el acabado pintó fuera de la silueta, fuera.
    canvas.drawImageRect(
      image,
      src,
      dst,
      silhouette(Colors.white, grow: edge, blend: BlendMode.dstIn),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DieCutPainter old) =>
      old.image != image ||
      old.earned != earned ||
      old.finish != finish ||
      old.light != light ||
      old.seed != seed;
}
