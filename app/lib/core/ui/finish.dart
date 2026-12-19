import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../album.dart' show Finish;
import 'motion.dart';
import 'stamp.dart';

/// Los acabados de los cromos y las pegatinas, dibujados en código: el
/// reflejo del papel satinado, la lámina de plata o de oro, el arcoíris
/// holográfico y la purpurina. La «luz» (de 0 a 1) dice dónde cae el
/// reflejo: cada cromo pegado tiene la suya, y en grande se mueve una vez al
/// abrirlo y al pasar el dedo.
abstract final class FinishColors {
  static const gold = [
    Color(0xFFFFF4C9),
    Color(0xFFE9B949),
    Color(0xFFB27C17),
    Color(0xFFF8DA7C),
    Color(0xFFC8921F),
    Color(0xFFFFEEB0),
  ];
  static const silver = [
    Color(0xFFFFFFFF),
    Color(0xFFC6CCD4),
    Color(0xFF8D949E),
    Color(0xFFE8EBEF),
    Color(0xFFA4ACB6),
    Color(0xFFF6F7F9),
  ];
  static const holo = [
    Color(0xFFFF8BD8),
    Color(0xFFFFD66E),
    Color(0xFF84F5B4),
    Color(0xFF72C8FF),
    Color(0xFFB892FF),
    Color(0xFFFF8BD8),
  ];
  static const holoPale = [
    Color(0xFFFFD8F2),
    Color(0xFFFFF1C4),
    Color(0xFFD2FBE3),
    Color(0xFFCDEBFF),
    Color(0xFFE6D8FF),
    Color(0xFFFFD8F2),
  ];
  static const glitterBase = [Color(0xFFFFE6F3), Color(0xFFFFD9EC), Color(0xFFFFF0F8)];
  static const sparkles = [
    Color(0xFFFFE27A),
    Color(0xFFFFFFFF),
    Color(0xFFFF9BD2),
    Color(0xFFCBB8FF),
    Color(0xFF9EE8FF),
  ];
}

/// La luz propia de un cromo pegado: siempre la misma para el mismo número.
double restingLight(int seed) => (stableHash('luz-$seed') % 1000) / 1000;

/// El borde del cromo o de la pegatina: blanco con brillo, o la lámina.
Gradient? finishEdge(Finish finish, double light) {
  final colors = switch (finish) {
    Finish.shine => null,
    Finish.silver => FinishColors.silver,
    Finish.gold => FinishColors.gold,
    Finish.holo => FinishColors.holoPale,
    Finish.glitter => FinishColors.glitterBase,
  };
  if (colors == null) return null;
  final shift = (light - 0.5) * 0.6;
  return LinearGradient(
    begin: Alignment(-1 + shift, -1),
    end: Alignment(1 + shift, 1),
    colors: colors,
    tileMode: TileMode.mirror,
  );
}

/// La etiqueta del nombre: lila, o de la misma lámina que el borde.
Gradient? finishPill(Finish finish, double light) => switch (finish) {
  Finish.shine || Finish.glitter => null,
  _ => finishEdge(finish, 1 - light),
};

/// El acabado sobre la cara del cromo (encima de la ilustración).
class FinishPainter extends CustomPainter {
  const FinishPainter({required this.finish, required this.light, required this.seed});

  final Finish finish;
  final double light;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (finish) {
      case Finish.shine:
        _gloss(canvas, rect, 0.3);
      case Finish.silver:
        canvas.drawRect(
          rect,
          Paint()
            ..color = const Color(0xFFDDE4EC).withValues(alpha: 0.22)
            ..blendMode = BlendMode.softLight,
        );
        _bands(canvas, rect, Colors.white, 0.42);
      case Finish.gold:
        canvas.drawRect(
          rect,
          Paint()
            ..color = const Color(0xFFFFC94A).withValues(alpha: 0.2)
            ..blendMode = BlendMode.softLight,
        );
        _bands(canvas, rect, const Color(0xFFFFF3C4), 0.45);
      case Finish.holo:
        _holo(canvas, rect);
      case Finish.glitter:
        _gloss(canvas, rect, 0.2);
        _sparkle(canvas, rect, density: 1 / 70, scale: size.width / 120);
    }
  }

  void _gloss(Canvas canvas, Rect rect, double strength) {
    final c = (light * 0.5).clamp(0.0, 0.5);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: strength),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: strength * 0.4),
          ],
          stops: [0, 0.2 + c * 0.5, 0.7, 1],
        ).createShader(rect),
    );
  }

  /// Dos franjas de reflejo en diagonal, que se mueven con la luz.
  void _bands(Canvas canvas, Rect rect, Color color, double alpha) {
    final p = -0.3 + light * 1.6;
    List<double> band(double at, double w) => [
      (at - w).clamp(0.0, 1.0),
      at.clamp(0.0, 1.0),
      (at + w).clamp(0.0, 1.0),
    ];
    final a = band(p, 0.09);
    final b = band(p + 0.28, 0.05);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
            color.withValues(alpha: 0),
            color.withValues(alpha: alpha * 0.7),
            color.withValues(alpha: 0),
          ],
          stops: [
            a[0],
            a[1],
            a[2],
            math.max(a[2], b[0]),
            math.max(a[2], b[1]),
            math.max(a[2], b[2]),
          ],
        ).createShader(rect),
    );
  }

  void _holo(Canvas canvas, Rect rect) {
    final w = rect.width;
    final shift = light * w * 1.2;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [for (final c in FinishColors.holo) c.withValues(alpha: 0.8)],
          tileMode: TileMode.mirror,
        ).createShader(Rect.fromLTWH(-shift, -shift * 0.6, w * 0.9, w * 0.9))
        ..blendMode = BlendMode.overlay,
    );
    // Rayas finas de difracción.
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 0.6;
    for (var x = -rect.height; x < w; x += 3.2) {
      canvas.drawLine(Offset(x, rect.height), Offset(x + rect.height, 0), line);
    }
    _bands(canvas, rect, Colors.white, 0.4);
  }

  /// Purpurina: puntos de colores y alguna estrella, siempre en el mismo
  /// sitio; la luz los hace titilar.
  void _sparkle(Canvas canvas, Rect rect, {required double density, required double scale}) {
    final r = math.Random(seed);
    final n = (rect.width * rect.height * density).clamp(12, 1600).toInt();
    final dot = Paint();
    for (var i = 0; i < n; i++) {
      final o = Offset(
        rect.left + r.nextDouble() * rect.width,
        rect.top + r.nextDouble() * rect.height,
      );
      final phase = r.nextDouble() * math.pi * 2;
      final glow = 0.5 + 0.5 * math.sin(light * math.pi * 4 + phase);
      dot.color = FinishColors.sparkles[r.nextInt(FinishColors.sparkles.length)].withValues(
        alpha: 0.35 + 0.6 * glow,
      );
      canvas.drawCircle(o, (0.4 + r.nextDouble() * 0.8) * scale, dot);
    }
    final star = Paint()..color = Colors.white;
    for (var i = 0; i < 7; i++) {
      final o = Offset(
        rect.left + r.nextDouble() * rect.width,
        rect.top + r.nextDouble() * rect.height,
      );
      final phase = r.nextDouble() * math.pi * 2;
      final s =
          (2 + r.nextDouble() * 3) *
          scale *
          (0.4 + 0.6 * (0.5 + 0.5 * math.sin(light * math.pi * 4 + phase)));
      canvas.drawPath(sparkleStar(o, s), star);
    }
  }

  @override
  bool shouldRepaint(FinishPainter old) =>
      old.finish != finish || old.light != light || old.seed != seed;
}

/// Una estrella de cuatro puntas, como un destello.
Path sparkleStar(Offset c, double s) => Path()
  ..moveTo(c.dx, c.dy - s)
  ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
  ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
  ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
  ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
  ..close();

/// La purpurina del borde: solo en el marco, fuera de la cara.
class FrameSparkle extends CustomPainter {
  const FrameSparkle({
    required this.light,
    required this.seed,
    required this.inset,
    this.radius = 0,
    this.border,
  });

  final double light;
  final int seed;

  /// Ancho del marco.
  final double inset;
  final double radius;

  /// La forma del marco, si no es un rectángulo de esquinas redondas.
  final ShapeBorder? border;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = switch (border) {
      final b? => b.getOuterPath(rect),
      null => Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))),
    };
    final inner = switch (border) {
      final b? => b.getOuterPath(rect.deflate(inset)),
      null =>
        Path()
          ..addRRect(RRect.fromRectAndRadius(rect.deflate(inset), Radius.circular(radius * 0.6))),
    };
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, outer, inner));
    FinishPainter(
      finish: Finish.glitter,
      light: light,
      seed: seed + 1,
    )._sparkle(canvas, Offset.zero & size, density: 1 / 9, scale: size.width / 140);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FrameSparkle old) =>
      old.light != light ||
      old.seed != seed ||
      old.inset != inset ||
      old.radius != radius ||
      old.border != border;
}

/// Da la luz a un cromo o pegatina en grande: el reflejo cruza una vez al
/// aparecer y luego sigue al dedo. Con «quitar animaciones», se queda quieto.
class FinishLight extends StatefulWidget {
  const FinishLight({super.key, required this.finish, required this.seed, required this.builder});

  final Finish finish;
  final int seed;
  final Widget Function(BuildContext context, double light) builder;

  @override
  State<FinishLight> createState() => _FinishLightState();
}

class _FinishLightState extends State<FinishLight> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  double _drag = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.finish.special && !Motion.reduced(context)) {
      _sweep.forward();
    } else {
      _sweep.value = 1;
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (d) => setState(() => _drag += d.delta.dx / 260),
      child: AnimatedBuilder(
        animation: _sweep,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_sweep.value);
          final light = (restingLight(widget.seed) - 0.8 + t * 0.8 + _drag) % 1.0;
          return widget.builder(context, light < 0 ? light + 1 : light);
        },
      ),
    );
  }
}
