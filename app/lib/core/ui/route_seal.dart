import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../collection.dart';
import '../content/catalog.dart';
import 'stamp.dart';
import 'theme.dart';

/// Sello de ruta: una escarapela con cintas, del color de la temática, que
/// se gana al escuchar todas las paradas de la ruta. Se distingue de los
/// sellos de parada, que son de tinta sobre papel. Mientras falte alguna
/// parada se ve en hueco, con un arco que se llena con lo escuchado.
class RouteSealArt extends StatelessWidget {
  const RouteSealArt({
    super.key,
    required this.topic,
    required this.heard,
    required this.total,
    this.complete = false,
  });

  final Topic topic;
  final int heard;
  final int total;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = AppColors.tint(topic.color);
    final ink = stampInk(topic.color);
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _RouteSealPainter(
          fill: fill,
          ink: ink,
          line: scheme.onSurface,
          // El hueco lleva el color de su temática, apagado: la tinta en
          // claro, el color vivo en oscuro, que la tinta apenas se ve.
          faint: scheme.brightness == Brightness.dark ? fill : ink,
          paper: AppColors.papel,
          motif: stampMotif('', topic.id),
          heard: heard,
          total: total,
          complete: complete,
        ),
      ),
    );
  }
}

class _RouteSealPainter extends CustomPainter {
  _RouteSealPainter({
    required this.fill,
    required this.ink,
    required this.line,
    required this.faint,
    required this.paper,
    required this.motif,
    required this.heard,
    required this.total,
    required this.complete,
  });

  final Color fill;
  final Color ink;
  final Color line;
  final Color faint;
  final Color paper;
  final IconData motif;
  final int heard;
  final int total;
  final bool complete;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    // La escarapela, algo por encima del centro, deja sitio a las cintas.
    final c = Offset(size.width / 2, size.height * 0.44);
    final r = s * 0.4;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.5, s * 0.016);

    if (complete) {
      // Cintas.
      for (final side in [-1.0, 1.0]) {
        final tail = Path()
          ..moveTo(c.dx + side * r * 0.18, c.dy + r * 0.5)
          ..lineTo(c.dx + side * r * 0.62, c.dy + r * 1.22)
          ..lineTo(c.dx + side * r * 0.4, c.dy + r * 1.12)
          ..lineTo(c.dx + side * r * 0.3, c.dy + r * 1.34)
          ..lineTo(c.dx - side * r * 0.08, c.dy + r * 0.6)
          ..close();
        canvas
          ..drawPath(tail, Paint()..color = ink)
          ..drawPath(tail, stroke..color = line);
      }
      final rosette = _rosette(c, r);
      canvas
        ..drawPath(rosette, Paint()..color = fill)
        ..drawPath(rosette, stroke..color = line);
      canvas
        ..drawCircle(c, r * 0.66, Paint()..color = paper)
        ..drawCircle(c, r * 0.66, stroke..color = line)
        ..drawCircle(
          c,
          r * 0.56,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.01,
        );
      _icon(canvas, c, r * 0.62, ink);
    } else {
      // En hueco: contorno discontinuo y el avance en un arco.
      _dashed(canvas, _rosette(c, r), stroke..color = faint.withValues(alpha: 0.55));
      canvas.drawCircle(
        c,
        r * 0.66,
        Paint()
          ..color = faint.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.05,
      );
      if (total > 0 && heard > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r * 0.66),
          -math.pi / 2,
          2 * math.pi * heard / total,
          false,
          Paint()
            ..color = faint
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.05,
        );
      }
      _icon(canvas, c, r * 0.56, faint.withValues(alpha: 0.6));
    }
  }

  /// Contorno de pétalos, como una escarapela.
  Path _rosette(Offset c, double r) {
    const petals = 14;
    final p = Path();
    for (var i = 0; i <= 360; i++) {
      final a = i * math.pi / 180 - math.pi / 2;
      final rr = r * (0.9 + 0.1 * math.cos(petals * a).abs());
      final pt = c + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final m in path.computeMetrics()) {
      final dash = m.length / 56;
      for (var d = 0.0; d < m.length; d += dash * 2) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
      }
    }
  }

  void _icon(Canvas canvas, Offset center, double size, Color color) {
    final p = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(motif.codePoint),
        style: TextStyle(
          inherit: false,
          color: color,
          fontSize: size,
          fontFamily: motif.fontFamily,
          package: motif.fontPackage,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, center - Offset(p.width / 2, p.height / 2));
  }

  @override
  bool shouldRepaint(_RouteSealPainter old) =>
      old.fill != fill ||
      old.line != line ||
      old.faint != faint ||
      old.heard != heard ||
      old.total != total ||
      old.complete != complete;
}

/// Icono y color de cada nivel.
(IconData, Color) levelLook(PassportLevel level) => switch (level.rank) {
  0 => (Icons.hearing, AppColors.celeste),
  1 => (Icons.directions_walk, AppColors.menta),
  2 => (Icons.hiking, AppColors.lima),
  3 => (Icons.history_edu, AppColors.coral),
  4 => (Icons.explore, AppColors.lila),
  _ => (Icons.auto_awesome, AppColors.amarillo),
};

/// Emblema de un nivel: un octógono de color con su icono y tantos puntos
/// como nivel. Sin alcanzar, en hueco.
class LevelEmblem extends StatelessWidget {
  const LevelEmblem({super.key, required this.level, this.size = 64, this.reached = true});

  final PassportLevel level;
  final double size;
  final bool reached;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = levelLook(level);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _EmblemPainter(
          fill: reached ? color : null,
          line: reached ? AppColors.tinta : scheme.onSurfaceVariant.withValues(alpha: 0.6),
          edge: scheme.onSurface,
          pips: level.rank,
        ),
        child: Center(
          child: Icon(
            icon,
            size: size * 0.42,
            color: reached ? AppColors.tinta : scheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter({required this.fill, required this.line, required this.edge, required this.pips});

  final Color? fill;
  final Color line;
  final Color edge;
  final int pips;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final c = size.center(Offset.zero);
    final r = s / 2 - s * 0.04;
    final shape = Path();
    for (var i = 0; i < 8; i++) {
      final a = math.pi / 8 + i * math.pi / 4;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? shape.moveTo(pt.dx, pt.dy) : shape.lineTo(pt.dx, pt.dy);
    }
    shape.close();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.5, s * 0.03);
    if (fill case final f?) {
      canvas
        ..drawPath(shape, Paint()..color = f)
        ..drawPath(shape, stroke..color = edge);
      canvas.drawCircle(
        c,
        r * 0.72,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.016,
      );
    } else {
      canvas.drawPath(shape, stroke..color = line);
    }
    // Los puntos del nivel, en arco por debajo del icono.
    for (var i = 0; i < pips; i++) {
      final a = math.pi / 2 + (i - (pips - 1) / 2) * 0.32;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.58,
        s * 0.03,
        Paint()..color = line,
      );
    }
  }

  @override
  bool shouldRepaint(_EmblemPainter old) =>
      old.fill != fill || old.line != line || old.edge != edge || old.pips != pips;
}
