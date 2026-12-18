import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cromo.dart' show AlbumColors;
import 'stamp.dart' show stableHash;
import 'theme.dart';

/// El fondo de una página del álbum, dibujado según la temática de la ruta
/// y distinto en cada ruta (sale de su clave): cielo de noche con tejados
/// para Misterio, estratos de tierra bajo la ciudad para Capas, cartas y
/// letra de mano para Amor y palabra, azulejos para Oficios y sabores,
/// guirnaldas y sol para De temporada y un mapa del tesoro para En familia.
/// Si la ruta tiene un fondo hecho (`album.json`), se usa ese.
class PageScene extends CustomPainter {
  PageScene({required this.topic, required String route}) : seed = stableHash(route);

  final String topic;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    switch (topic) {
      case 'misterio':
        _night(canvas, size, r);
      case 'capas':
        _strata(canvas, size, r);
      case 'amor-y-palabra':
        _letters(canvas, size, r);
      case 'oficios-y-sabores':
        _tiles(canvas, size, r);
      case 'temporada':
        _fiesta(canvas, size, r);
      case 'en-familia':
        _treasureMap(canvas, size, r);
      default:
        _confetti(canvas, size, r, 30);
    }
  }

  @override
  bool shouldRepaint(PageScene old) => old.topic != topic || old.seed != seed;

  // Misterio: cielo de noche, luna, estrellas y tejados con ventanas.
  void _night(Canvas c, Size s, math.Random r) {
    final w = s.width;
    final sky = math.min(s.height * 0.46, w * 1.05);
    final rect = Rect.fromLTWH(0, 0, w, sky * 1.35);
    c.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF211A44),
            const Color(0xFF4B3C98),
            AppColors.lila.withValues(alpha: 0.75),
            AlbumColors.paper.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 0.72, 1],
        ).createShader(rect),
    );
    for (var i = 0; i < 46; i++) {
      final o = Offset(r.nextDouble() * w, r.nextDouble() * sky * 0.75);
      c.drawCircle(
        o,
        0.6 + r.nextDouble() * 1.3,
        Paint()..color = Colors.white.withValues(alpha: 0.35 + r.nextDouble() * 0.6),
      );
    }
    for (var i = 0; i < 4; i++) {
      _sparkle(
        c,
        Offset(r.nextDouble() * w, r.nextDouble() * sky * 0.6),
        w * (0.018 + r.nextDouble() * 0.015),
        Colors.white.withValues(alpha: 0.9),
      );
    }
    final moonAt = Offset(w * (0.12 + r.nextDouble() * 0.2), sky * 0.2);
    final mr = w * 0.07;
    c.drawCircle(moonAt, mr * 2.4, Paint()..color = const Color(0x22FFF1B8));
    c.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moonAt, radius: mr)),
        Path()..addOval(
          Rect.fromCircle(center: moonAt + Offset(mr * 0.5, -mr * 0.25), radius: mr * 0.88),
        ),
      ),
      Paint()..color = const Color(0xFFFFF1B8),
    );
    final base = sky * 0.98;
    _skyline(c, w, base, r, fill: const Color(0xFF1C1636), windows: const Color(0xFFFFD65C));
    final ground = Rect.fromLTWH(0, base - 1, w, w * 0.22);
    c.drawRect(
      ground,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF1C1636), const Color(0xFF1C1636).withValues(alpha: 0)],
        ).createShader(ground),
    );
  }

  // Capas: la ciudad de línea arriba y, debajo, sus capas con cosas enterradas.
  void _strata(Canvas c, Size s, math.Random r) {
    final w = s.width;
    final h = s.height;
    final top = math.max(h * 0.34, w * 0.62);
    _skyline(
      c,
      w,
      top + 2,
      r,
      fill: AlbumColors.ink.withValues(alpha: 0.07),
      outline: AlbumColors.ink.withValues(alpha: 0.45),
    );
    const colors = [
      Color(0xFFFFE27A),
      Color(0xFFF3C062),
      Color(0xFFE29A63),
      Color(0xFFC9784F),
      Color(0xFF9E5E42),
    ];
    final band = (h - top) / colors.length;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AlbumColors.ink.withValues(alpha: 0.25);
    for (final (i, color) in colors.indexed) {
      final y0 = top + i * band;
      final f = 1.5 + r.nextDouble() * 2;
      final ph = r.nextDouble() * math.pi * 2;
      final amp = band * (0.08 + r.nextDouble() * 0.1);
      final edge = Path()..moveTo(0, y0);
      for (var x = 0.0; x <= w; x += 6) {
        edge.lineTo(x, y0 + math.sin(x / w * math.pi * 2 * f + ph) * amp);
      }
      final fill = Path.from(edge)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(fill, Paint()..color = color.withValues(alpha: 0.62));
      c.drawPath(edge, line);
    }
    // Lo que guarda cada capa: monedas, vasijas, capiteles y teselas.
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = AlbumColors.ink.withValues(alpha: 0.4);
    for (var i = 0; i < 7; i++) {
      final at = Offset(
        w * (0.08 + r.nextDouble() * 0.84),
        top + band * (0.6 + r.nextDouble() * 4),
      );
      final k = w * (0.03 + r.nextDouble() * 0.025);
      switch (i % 4) {
        case 0:
          c.drawCircle(at, k * 0.6, ink);
          c.drawCircle(at, k * 0.35, ink);
        case 1:
          c.drawPath(
            Path()
              ..moveTo(at.dx - k * 0.25, at.dy - k)
              ..lineTo(at.dx + k * 0.25, at.dy - k)
              ..quadraticBezierTo(at.dx + k * 0.9, at.dy, at.dx, at.dy + k)
              ..quadraticBezierTo(at.dx - k * 0.9, at.dy, at.dx - k * 0.25, at.dy - k),
            ink,
          );
        case 2:
          c.drawRect(Rect.fromCenter(center: at, width: k * 1.6, height: k * 0.4), ink);
          c.drawRect(
            Rect.fromCenter(center: at + Offset(0, k * 0.5), width: k, height: k * 0.6),
            ink,
          );
        default:
          for (var j = 0; j < 4; j++) {
            c.drawRect(
              Rect.fromLTWH(
                at.dx + (j % 2) * k * 0.55,
                at.dy + (j ~/ 2) * k * 0.55,
                k * 0.45,
                k * 0.45,
              ),
              ink,
            );
          }
      }
    }
  }

  // Amor y palabra: manchas coral, renglones de letra de mano y corazones.
  void _letters(Canvas c, Size s, math.Random r) {
    final w = s.width;
    final h = s.height;
    for (final at in [Offset(w * 0.95, h * 0.04), Offset(0, h * 0.55), Offset(w, h * 0.95)]) {
      final rad = w * (0.45 + r.nextDouble() * 0.2);
      c.drawCircle(
        at,
        rad,
        Paint()
          ..shader = RadialGradient(
            colors: [AppColors.coral.withValues(alpha: 0.32), AppColors.coral.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: at, radius: rad)),
      );
    }
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB8432F).withValues(alpha: 0.32);
    final a = w / 70;
    for (var i = 0; i < 9; i++) {
      final y0 = h * 0.04 + i * h * 0.105 + r.nextDouble() * 8;
      var x0 = -r.nextDouble() * w * 0.2;
      while (x0 < w) {
        final word = 6 + r.nextInt(14);
        final p = Path();
        final amp = a * (0.9 + r.nextDouble() * 0.6);
        for (var t = 0.0; t <= word.toDouble(); t += 0.25) {
          final x = x0 + a * t * 1.4 - a * 1.3 * math.sin(t * 2);
          final y = y0 - amp * math.cos(t * 2) - (t % 3 < 0.5 ? amp * 0.8 : 0);
          t == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
        }
        c.drawPath(p, pen);
        x0 += a * word * 1.4 + a * (2 + r.nextDouble() * 4);
      }
    }
    final heart = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = AppColors.coral.withValues(alpha: 0.7);
    for (var i = 0; i < 6; i++) {
      final at = Offset(r.nextDouble() * w, r.nextDouble() * h);
      c.drawPath(_heart(at, w * (0.03 + r.nextDouble() * 0.035)), heart);
    }
  }

  // Oficios y sabores: cenefas de azulejos arriba y abajo.
  void _tiles(Canvas c, Size s, math.Random r) {
    final w = s.width;
    final h = s.height;
    final n = 6;
    final t = w / n;
    final rows = (h * 0.07 / t).ceil().clamp(1, 2);
    final accent = [
      const Color(0xFF2F7F7A),
      const Color(0xFF3557A6),
      AppColors.coral,
    ][r.nextInt(3)];
    for (var row = 0; row < rows; row++) {
      for (var i = 0; i < n; i++) {
        _tile(c, Offset(i * t, row * t), t, accent);
        _tile(c, Offset(i * t, h - (row + 1) * t), t, accent);
      }
    }
    // Vapor de los guisos y virutas del taller, por medio.
    final steam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: 0.18);
    for (var i = 0; i < 7; i++) {
      final x = r.nextDouble() * w;
      final y = rows * t + r.nextDouble() * (h - 2 * rows * t);
      final p = Path()..moveTo(x, y);
      for (var k = 1; k <= 3; k++) {
        p.quadraticBezierTo(x + (k.isOdd ? 10 : -10), y - k * 12 + 6, x, y - k * 12);
      }
      c.drawPath(p, steam);
    }
  }

  void _tile(Canvas c, Offset o, double t, Color accent) {
    final rect = o & Size(t, t);
    c.drawRect(rect, Paint()..color = const Color(0xFFFFFBEF));
    final center = rect.center;
    final q = Paint()..color = accent.withValues(alpha: 0.85);
    for (final corner in [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight]) {
      c.drawCircle(corner, t * 0.2, q);
    }
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final a = k * math.pi / 8 - math.pi / 2;
      final rr = k.isEven ? t * 0.34 : t * 0.2;
      final p = center + Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    c.drawPath(star, Paint()..color = AppColors.lima);
    c.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AlbumColors.ink.withValues(alpha: 0.5),
    );
    c.drawCircle(center, t * 0.08, Paint()..color = accent);
    c.drawRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = AlbumColors.ink.withValues(alpha: 0.25),
    );
  }

  // De temporada: sol con rayos, guirnalda de banderines y confeti.
  void _fiesta(Canvas c, Size s, math.Random r) {
    final w = s.width;
    final h = s.height;
    final skyRect = Rect.fromLTWH(0, 0, w, h * 0.45);
    c.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.celeste.withValues(alpha: 0.8),
            AppColors.celeste.withValues(alpha: 0),
          ],
        ).createShader(skyRect),
    );
    final sun = Offset(w * 0.92, h * 0.02);
    final rayLen = w * 0.9;
    final ray = Paint()..color = AppColors.amarillo.withValues(alpha: 0.35);
    for (var k = 0; k < 18; k += 2) {
      final a0 = k * math.pi / 18 + math.pi / 2;
      final a1 = (k + 1) * math.pi / 18 + math.pi / 2;
      c.drawPath(
        Path()
          ..moveTo(sun.dx, sun.dy)
          ..lineTo(sun.dx + math.cos(a0) * rayLen, sun.dy + math.sin(a0) * rayLen)
          ..lineTo(sun.dx + math.cos(a1) * rayLen, sun.dy + math.sin(a1) * rayLen)
          ..close(),
        ray,
      );
    }
    c.drawCircle(sun, w * 0.12, Paint()..color = AppColors.amarillo);
    const flags = [
      AppColors.coral,
      AppColors.amarillo,
      AppColors.lila,
      AppColors.menta,
      AppColors.celeste,
    ];
    for (var g = 0; g < 2; g++) {
      final y0 = h * (0.012 + g * 0.05);
      final sag = w * (0.06 + r.nextDouble() * 0.04);
      final p0 = Offset(-4, y0);
      final p2 = Offset(w + 4, y0 + h * 0.01);
      final p1 = Offset(w / 2, y0 + sag * 2);
      final string = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);
      c.drawPath(
        string,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AlbumColors.ink.withValues(alpha: 0.55),
      );
      final count = 9;
      for (var i = 0; i < count; i++) {
        final t = (i + 0.5 + (g * 0.5)) / (count + 0.5);
        Offset at(double t) => p0 * ((1 - t) * (1 - t)) + p1 * (2 * (1 - t) * t) + p2 * (t * t);
        final a = at(t);
        final b = at(math.min(1, t + 0.05));
        final fw = (b - a).distance;
        final flag = Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + fw * 1.25)
          ..close();
        c.drawPath(flag, Paint()..color = flags[(i + g * 2) % flags.length]);
        c.drawPath(
          flag,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = AlbumColors.ink.withValues(alpha: 0.45),
        );
      }
    }
    _confetti(c, s, r, 40);
  }

  // En familia: papel de mapa, un camino de puntos con su cruz, rosa de los
  // vientos y olas.
  void _treasureMap(Canvas c, Size s, math.Random r) {
    final w = s.width;
    final h = s.height;
    for (var i = 0; i < 8; i++) {
      final at = Offset(r.nextDouble() * w, r.nextDouble() * h);
      final rad = w * (0.2 + r.nextDouble() * 0.25);
      c.drawCircle(
        at,
        rad,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFE6D3A3).withValues(alpha: 0.5), const Color(0x00E6D3A3)],
          ).createShader(Rect.fromCircle(center: at, radius: rad)),
      );
    }
    for (var i = 0; i < 5; i++) {
      final at = Offset(r.nextDouble() * w, h * 0.15 + r.nextDouble() * h * 0.75);
      final rad = w * (0.08 + r.nextDouble() * 0.07);
      c.drawOval(
        Rect.fromCenter(center: at, width: rad * 2.2, height: rad * 1.4),
        Paint()..color = AppColors.menta.withValues(alpha: 0.35),
      );
    }
    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3E8FC0).withValues(alpha: 0.35);
    for (var i = 0; i < 10; i++) {
      final at = Offset(r.nextDouble() * w, r.nextDouble() * h);
      final k = w * 0.025;
      c.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(at.dx + k / 2, at.dy - k / 2, at.dx + k, at.dy)
          ..quadraticBezierTo(at.dx + k * 1.5, at.dy + k / 2, at.dx + k * 2, at.dy),
        wave,
      );
    }
    final pts = [
      Offset(w * 0.06, h * 0.06),
      Offset(w * (0.3 + r.nextDouble() * 0.3), h * 0.28),
      Offset(w * (0.1 + r.nextDouble() * 0.2), h * 0.5),
      Offset(w * (0.6 + r.nextDouble() * 0.3), h * 0.7),
      Offset(w * 0.8, h * 0.9),
    ];
    final trail = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      trail.cubicTo(a.dx, (a.dy + b.dy) / 2, b.dx, (a.dy + b.dy) / 2, b.dx, b.dy);
    }
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = AlbumColors.ink.withValues(alpha: 0.45);
    for (final m in trail.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 13) {
        c.drawPath(m.extractPath(d, math.min(d + 6, m.length)), dash);
      }
    }
    final x = pts.last;
    final k = w * 0.035;
    final red = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = AppColors.coral;
    c.drawLine(x + Offset(-k, -k), x + Offset(k, k), red);
    c.drawLine(x + Offset(k, -k), x + Offset(-k, k), red);
    final rose = Offset(w * 0.15, h * 0.93);
    final rr = w * 0.07;
    c.drawCircle(
      rose,
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AlbumColors.ink.withValues(alpha: 0.5),
    );
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final len = i.isEven ? rr * (i == 0 ? 1.25 : 0.95) : rr * 0.3;
      final p = rose + Offset(math.cos(a) * len, math.sin(a) * len);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    c.drawPath(star, Paint()..color = AppColors.menta);
    c.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AlbumColors.ink.withValues(alpha: 0.7),
    );
  }

  void _confetti(Canvas c, Size s, math.Random r, int n) {
    const colors = [
      AppColors.coral,
      AppColors.amarillo,
      AppColors.lila,
      AppColors.menta,
      AppColors.celeste,
    ];
    for (var i = 0; i < n; i++) {
      final at = Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);
      final paint = Paint()..color = colors[r.nextInt(colors.length)].withValues(alpha: 0.75);
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(r.nextDouble() * math.pi);
      if (i.isEven) {
        c.drawRect(const Rect.fromLTWH(-4, -1.5, 8, 3), paint);
      } else {
        c.drawCircle(Offset.zero, 2.2, paint);
      }
      c.restore();
    }
  }
}

/// Tejados de una ciudad cualquiera, al azar: torres, cúpulas, almenas y
/// casas. No es el perfil de ninguna ciudad.
void _skyline(
  Canvas c,
  double w,
  double base,
  math.Random r, {
  required Color fill,
  Color? windows,
  Color? outline,
}) {
  final p = Path()..moveTo(0, base);
  final lit = <Rect>[];
  var x = 0.0;
  while (x < w) {
    final bw = w * (0.06 + r.nextDouble() * 0.09);
    final bh = w * (0.05 + r.nextDouble() * 0.1);
    final top = base - bh;
    final kind = r.nextInt(6);
    switch (kind) {
      case 0:
        final th = bh + w * 0.08;
        p
          ..lineTo(x, base - th)
          ..lineTo(x + bw / 2, base - th - w * 0.05)
          ..lineTo(x + bw, base - th);
      case 1:
        p
          ..lineTo(x, top)
          ..arcToPoint(Offset(x + bw, top), radius: Radius.circular(bw / 2));
      case 2:
        p
          ..lineTo(x, top)
          ..lineTo(x + bw / 2, top - w * 0.03)
          ..lineTo(x + bw, top);
      case 3:
        final m = bw / 5;
        p.lineTo(x, top - m);
        for (var k = 0; k < 5; k++) {
          final y = k.isEven ? top - m : top;
          p
            ..lineTo(x + k * m, y)
            ..lineTo(x + (k + 1) * m, y);
        }
      default:
        p
          ..lineTo(x, top)
          ..lineTo(x + bw, top);
    }
    if (windows != null) {
      for (var k = 0; k < 2; k++) {
        if (r.nextDouble() < 0.55) {
          lit.add(
            Rect.fromLTWH(
              x + bw * (0.2 + r.nextDouble() * 0.5),
              top + bh * (0.25 + r.nextDouble() * 0.45),
              w * 0.012,
              w * 0.018,
            ),
          );
        }
      }
    }
    x += bw;
  }
  p
    ..lineTo(w, base)
    ..close();
  c.drawPath(p, Paint()..color = fill);
  if (outline != null) {
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round
        ..color = outline,
    );
  }
  for (final l in lit) {
    c.drawRect(l, Paint()..color = windows!);
  }
}

Path _heart(Offset c, double s) => Path()
  ..moveTo(c.dx, c.dy + s * 0.55)
  ..cubicTo(c.dx - s * 1.1, c.dy - s * 0.1, c.dx - s * 0.55, c.dy - s * 0.95, c.dx, c.dy - s * 0.35)
  ..cubicTo(c.dx + s * 0.55, c.dy - s * 0.95, c.dx + s * 1.1, c.dy - s * 0.1, c.dx, c.dy + s * 0.55)
  ..close();

void _sparkle(Canvas c, Offset at, double k, Color color) {
  final p = Path()
    ..moveTo(at.dx, at.dy - k)
    ..quadraticBezierTo(at.dx, at.dy, at.dx + k, at.dy)
    ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + k)
    ..quadraticBezierTo(at.dx, at.dy, at.dx - k, at.dy)
    ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - k)
    ..close();
  c.drawPath(p, Paint()..color = color);
}

/// Tres trazos cortos que salen de un punto, como los que se dibujan a mano
/// para llamar la atención.
class Burst extends CustomPainter {
  const Burst({this.color = AppColors.lila, this.angle = 0});

  final Color color;

  /// Hacia dónde mira el trazo del medio, en radianes.
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = size.shortestSide * 0.16
      ..strokeCap = StrokeCap.round
      ..color = color;
    final o = Offset(size.width / 2, size.height / 2);
    final len = size.shortestSide * 0.5;
    for (final d in [-0.55, 0.0, 0.55]) {
      final a = angle + d;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(o + dir * len * 0.15, o + dir * len * (d == 0 ? 1 : 0.8), paint);
    }
  }

  @override
  bool shouldRepaint(Burst old) => old.color != color || old.angle != angle;
}

/// Subrayado a mano, de rotulador.
class Swash extends CustomPainter {
  const Swash({this.color = AppColors.lila});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.02, h * 0.75)
        ..quadraticBezierTo(w * 0.45, h * 0.15, w * 0.98, h * 0.35),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(Swash old) => old.color != color;
}

/// Borde de abajo de la página, ondulado, de color.
class WavyEdge extends StatelessWidget {
  const WavyEdge({super.key, this.color = AppColors.lila, this.height = 18});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(painter: _Waves(color)),
  );
}

class _Waves extends CustomPainter {
  const _Waves(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final step = h * 2.6;
    final p = Path()..moveTo(0, size.height);
    p.lineTo(0, h * 0.5);
    for (var x = 0.0; x < size.width; x += step) {
      p.quadraticBezierTo(x + step / 2, -h * 0.25, x + step, h * 0.5);
    }
    p
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(_Waves old) => old.color != color;
}

/// Una tira de cinta adhesiva de papel, translúcida.
class Tape extends StatelessWidget {
  const Tape({super.key, this.width = 54, this.angle = -0.5, this.color = AppColors.lila});

  final double width;
  final double angle;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      width: width,
      height: width * 0.3,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.55),
        border: Border.symmetric(
          vertical: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1),
        ),
      ),
    ),
  );
}
