import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../content/catalog.dart';
import '../content/models.dart';
import 'theme.dart';

/// Contorno exterior del sello.
enum StampShape { ring, scallop, octagon, square, hexagon, perforated }

/// Cómo es el sello de una parada: se deduce siempre igual de la ruta y de la
/// parada, sin datos aparte.
class StampDesign {
  const StampDesign({
    required this.shape,
    required this.motif,
    required this.ink,
    required this.label,
    required this.tilt,
    required this.seed,
  });

  final StampShape shape;

  /// Dibujo del centro, según el lugar o el tema de la parada.
  final IconData motif;

  /// Tinta de la temática de la ruta, oscurecida para que se lea en papel.
  final Color ink;

  /// Nombre corto que rodea el sello.
  final String label;

  /// Giro con el que queda estampado (radianes).
  final double tilt;

  /// Semilla del desgaste de la tinta.
  final int seed;

  factory StampDesign.of({
    required String routeKey,
    required Topic topic,
    required StopContent stop,
    required int index,
  }) {
    final h = stableHash(stop.id);
    return StampDesign(
      // Consecutivas en la ruta, nunca con la misma forma.
      shape: StampShape.values[(stableHash(routeKey) + index) % StampShape.values.length],
      motif: stampMotif(stop.title, topic.id),
      ink: stampInk(topic.color),
      label: stampLabel(stop.title),
      tilt: ((h % 1000) / 1000 - 0.5) * 0.42,
      seed: h,
    );
  }
}

/// FNV-1a de 32 bits: el mismo número en cualquier móvil y versión.
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

Color stampInk(String colorName) {
  final hsl = HSLColor.fromColor(AppColors.tint(colorName));
  return hsl.withLightness(0.36).withSaturation(math.min(1, hsl.saturation + 0.1)).toColor();
}

/// Nombre para el borde del sello, sin lo que sobra:
/// «Pista 2: el puente y su ángel» → «EL PUENTE Y SU ÁNGEL»;
/// «Mezquita-Catedral, por fuera» → «MEZQUITA-CATEDRAL».
String stampLabel(String title) {
  var t = title.replaceAll(RegExp(r'\s*\(opcional\)'), '');
  t = t.replaceFirst(RegExp(r'^Pista \d+:\s*'), '');
  final cut = t.indexOf(RegExp('[:,]'));
  if (cut > 0) t = t.substring(0, cut);
  // «Puente Romano y Molino de la Albolafia» → «PUENTE ROMANO».
  final and = t.indexOf(' y ');
  if (t.length > 26 && and > 8) t = t.substring(0, and);
  return t.trim().toUpperCase();
}

String _plain(String s) {
  const from = 'áéíóúüÁÉÍÓÚÜ';
  const to = 'aeiouuAEIOUU';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString().toLowerCase();
}

/// Por orden: gana la primera pista que aparece en el título.
const _motifs = <(List<String>, IconData)>[
  (['enamorad', 'amor', 'abrazamozas', 'panuelo'], Icons.favorite),
  (['lucano', 'juan de mena', 'gongora', 'ibn hazm', 'poeta'], Icons.history_edu),
  (['seneca', 'averroes', 'maimonides'], Icons.menu_book),
  (['lapida'], Icons.description),
  (['quien pago'], Icons.payments),
  (['lados'], Icons.straighten),
  (['huida'], Icons.directions_run),
  (['iglesia', 'basilica'], Icons.church),
  (['triunfo'], Icons.auto_awesome),
  (['puente'], Icons.water),
  (['angel'], Icons.auto_awesome),
  (['alcazar'], Icons.castle),
  (['torre'], Icons.fort),
  (['muralla'], Icons.fence),
  (['mezquita'], Icons.mosque),
  (['sinagoga'], Icons.synagogue),
  (['templo', 'cercadilla'], Icons.account_balance),
  (['molino', 'albolafia'], Icons.settings),
  (['puerta', 'arco', 'portillo'], Icons.door_front_door),
  (['posada'], Icons.bed),
  (['mercado'], Icons.storefront),
  (['esparteria'], Icons.shopping_basket),
  (['lineros', 'badanas'], Icons.content_cut),
  (['san eloy'], Icons.handyman),
  (['flores', 'regaora', 'empedrada', 'patio'], Icons.local_florist),
  (['feria', 'paseo'], Icons.festival),
  (['zambomba'], Icons.music_note),
  (['navidad', 'pastores'], Icons.star),
  (['faroles'], Icons.light),
  (['noche', 'osario', 'don gome'], Icons.nightlight),
  (['tesoro'], Icons.key),
  (['brillante'], Icons.light_mode),
  (['salon rico'], Icons.diamond),
  (['casa'], Icons.cottage),
  (['caida'], Icons.history),
  (['corredera'], Icons.apartment),
  (['rio', 'riada'], Icons.waves),
  (['cuesta'], Icons.stairs),
  (['revueltas'], Icons.alt_route),
  (['cabezas'], Icons.face),
  (['potro'], Icons.water_drop),
  (['calle'], Icons.signpost),
  (['pista'], Icons.search),
];

IconData stampMotif(String title, String topicId) {
  final t = _plain(title);
  for (final (keys, icon) in _motifs) {
    if (keys.any(t.contains)) return icon;
  }
  return switch (topicId) {
    'misterio' => Icons.nightlight,
    'capas' => Icons.layers,
    'amor-y-palabra' => Icons.favorite,
    'oficios-y-sabores' => Icons.handyman,
    'temporada' => Icons.event,
    'en-familia' => Icons.search,
    _ => Icons.place,
  };
}

/// Sello de una parada. Sin fecha, se dibuja apagado: lo que falta por
/// conseguir.
class StampArt extends StatelessWidget {
  const StampArt({
    super.key,
    required this.design,
    required this.number,
    required this.footer,
    this.got = true,
    this.faded,
    this.paper = Colors.white,
  });

  final StampDesign design;
  final int number;

  /// Texto de abajo: ciudad y fecha.
  final String footer;
  final bool got;

  /// Tinta de los sellos aún sin conseguir.
  final Color? faded;

  /// Color del papel, para el desgaste de la tinta.
  final Color paper;

  @override
  Widget build(BuildContext context) {
    final ink = got ? design.ink : (faded ?? Theme.of(context).colorScheme.outline);
    return AspectRatio(
      aspectRatio: 1,
      child: Transform.rotate(
        angle: got ? design.tilt : 0,
        child: CustomPaint(
          painter: _StampPainter(
            design: design,
            ink: got ? ink : ink.withValues(alpha: 0.5),
            number: number,
            footer: footer,
            worn: got,
            paper: paper,
          ),
        ),
      ),
    );
  }
}

class _StampPainter extends CustomPainter {
  _StampPainter({
    required this.design,
    required this.ink,
    required this.number,
    required this.footer,
    required this.worn,
    required this.paper,
  });

  final StampDesign design;
  final Color ink;
  final int number;
  final String footer;
  final bool worn;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final c = size.center(Offset.zero);
    final r = s / 2 - s * 0.03;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(_outline(design.shape, c, r), line..strokeWidth = s * 0.03);
    canvas.drawCircle(c, r * 0.84, line..strokeWidth = s * 0.012);
    canvas.drawCircle(c, r * 0.56, line..strokeWidth = s * 0.008);

    final band = r * 0.70;
    final top = _arcText(canvas, c, band, design.label, s * 0.074, maxAngle: 3.4, top: true);
    final bottom = _arcText(canvas, c, band, footer, s * 0.058, maxAngle: 2.0, top: false);
    // Separadores en medio del hueco entre el nombre y el pie.
    final gap = math.pi - (top + bottom) / 2;
    if (gap > 0.22) {
      final mid = (top - bottom) / 4;
      for (final a in [mid, math.pi - mid]) {
        final p = c + Offset(math.cos(a), math.sin(a)) * band;
        canvas.drawCircle(p, s * 0.014, Paint()..color = ink);
      }
    }

    _icon(canvas, c - Offset(0, r * 0.12), s * 0.25);
    final n = _text('$number', s * 0.085, FontWeight.w700, AppFonts.display);
    n.paint(canvas, c + Offset(-n.width / 2, r * 0.22));

    if (worn) _wear(canvas, c, r, s);
  }

  Path _outline(StampShape shape, Offset c, double r) {
    switch (shape) {
      case StampShape.ring:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r));
      case StampShape.scallop:
        const bumps = 26;
        final p = Path();
        for (var i = 0; i <= 360; i++) {
          final a = i * math.pi / 180;
          final rr = r - r * 0.05 * (0.5 + 0.5 * math.cos(bumps * a));
          final pt = c + Offset(math.cos(a), math.sin(a)) * rr;
          i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
        }
        return p..close();
      case StampShape.octagon:
        return _polygon(c, r, 8, math.pi / 8);
      case StampShape.hexagon:
        return _polygon(c, r, 6, 0);
      case StampShape.square:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: c, radius: r * 0.92),
            Radius.circular(r * 0.24),
          ),
        );
      case StampShape.perforated:
        final rect = Rect.fromCircle(center: c, radius: r * 0.94);
        final holes = Path();
        const per = 9;
        final step = rect.width / per;
        for (var i = 0; i <= per; i++) {
          final d = i * step;
          for (final o in [
            Offset(rect.left + d, rect.top),
            Offset(rect.left + d, rect.bottom),
            Offset(rect.left, rect.top + d),
            Offset(rect.right, rect.top + d),
          ]) {
            holes.addOval(Rect.fromCircle(center: o, radius: step * 0.28));
          }
        }
        return Path.combine(PathOperation.difference, Path()..addRect(rect), holes);
    }
  }

  Path _polygon(Offset c, double r, int sides, double start) {
    final p = Path();
    for (var i = 0; i < sides; i++) {
      final a = start + i * 2 * math.pi / sides;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  TextPainter _text(String t, double size, FontWeight weight, String family) => TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(color: ink, fontSize: size, fontWeight: weight, fontFamily: family),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  /// Texto a lo largo del círculo: arriba se lee de izquierda a derecha por
  /// fuera; abajo, también de izquierda a derecha, con las letras de pie.
  /// Devuelve el ángulo que ocupa.
  double _arcText(
    Canvas canvas,
    Offset c,
    double radius,
    String text,
    double size, {
    required double maxAngle,
    required bool top,
  }) {
    var t = text;
    var f = size;
    List<TextPainter> glyphs() => [
      for (final ch in t.runes)
        _text(String.fromCharCode(ch), f, FontWeight.w700, AppFonts.display),
    ];
    double spread(List<TextPainter> g) =>
        g.fold<double>(0, (a, p) => a + p.width + f * 0.12) / radius;

    var g = glyphs();
    if (spread(g) > maxAngle) {
      f = math.max(size * 0.68, f * maxAngle / spread(g));
      g = glyphs();
    }
    // Si aún no cabe, se quitan palabras del final (y las que quedan
    // colgando: «DE», «LA»…).
    const loose = {'DE', 'DEL', 'LA', 'LAS', 'LOS', 'EL', 'Y', 'A', 'EN'};
    while (spread(g) > maxAngle && t.contains(' ')) {
      final words = t.split(' ')..removeLast();
      while (words.length > 1 && loose.contains(words.last)) {
        words.removeLast();
      }
      t = words.join(' ');
      g = glyphs();
    }

    final total = spread(g);
    var a = top ? -math.pi / 2 - total / 2 : math.pi / 2 + total / 2;
    for (final p in g) {
      final step = (p.width + f * 0.12) / radius;
      final mid = top ? a + step / 2 : a - step / 2;
      canvas
        ..save()
        ..translate(c.dx + math.cos(mid) * radius, c.dy + math.sin(mid) * radius)
        ..rotate(top ? mid + math.pi / 2 : mid - math.pi / 2);
      p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
      canvas.restore();
      a = top ? a + step : a - step;
    }
    return total;
  }

  void _icon(Canvas canvas, Offset center, double size) {
    final m = design.motif;
    final p = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(m.codePoint),
        style: TextStyle(
          inherit: false,
          color: ink,
          fontSize: size,
          fontFamily: m.fontFamily,
          package: m.fontPackage,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, center - Offset(p.width / 2, p.height / 2));
  }

  /// Huecos sin tinta, como en un sello de verdad.
  void _wear(Canvas canvas, Offset c, double r, double s) {
    final rnd = math.Random(design.seed);
    final paint = Paint()..color = paper;
    for (var i = 0; i < 36; i++) {
      final a = rnd.nextDouble() * 2 * math.pi;
      final d = r * math.sqrt(rnd.nextDouble()) * 1.02;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * d,
        s * (0.004 + rnd.nextDouble() * 0.01),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StampPainter old) =>
      old.design != design || old.ink != ink || old.footer != footer || old.worn != worn;
}
