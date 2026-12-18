import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../content/catalog.dart';
import 'theme.dart';

/// Piezas del estilo «pop editorial»: manchas recortadas, pegatinas,
/// retícula de puntos y la ilustración de cada temática.

enum BlobKind { squircle, flower, pebble }

/// Recorte en forma de mancha: superelipse, flor o canto rodado.
class BlobClipper extends CustomClipper<Path> {
  const BlobClipper(this.kind, {this.seed = 0});

  final BlobKind kind;
  final int seed;

  @override
  Path getClip(Size size) => blobPath(kind, size, seed: seed);

  @override
  bool shouldReclip(BlobClipper old) => old.kind != kind || old.seed != seed;
}

Path blobPath(BlobKind kind, Size size, {int seed = 0}) {
  final c = size.center(Offset.zero);
  final rx = size.width / 2;
  final ry = size.height / 2;
  const steps = 120;
  final points = <Offset>[];
  for (var i = 0; i < steps; i++) {
    final t = 2 * math.pi * i / steps;
    final cosT = math.cos(t);
    final sinT = math.sin(t);
    double x;
    double y;
    switch (kind) {
      case BlobKind.squircle:
        // Superelipse con n = 5: casi cuadrado, esquinas muy redondas.
        const e = 2 / 5;
        x = rx * cosT.sign * math.pow(cosT.abs(), e);
        y = ry * sinT.sign * math.pow(sinT.abs(), e);
      case BlobKind.flower:
        final lobes = 8 + seed % 3 * 2;
        final r = 0.9 + 0.1 * math.cos(lobes * t);
        x = rx * r * cosT;
        y = ry * r * sinT;
      case BlobKind.pebble:
        final r = 0.88 + 0.07 * math.sin(2 * t + seed) + 0.05 * math.cos(3 * t + seed * 1.7);
        x = rx * r * cosT;
        y = ry * r * sinT;
    }
    points.add(c + Offset(x, y));
  }
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final p in points.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Ilustración generativa de una temática dentro de una mancha. Sustituye a
/// las fotos hasta que haya fotos propias o con derechos claros.
class TopicArt extends StatelessWidget {
  const TopicArt({
    super.key,
    required this.topic,
    this.kind = BlobKind.squircle,
    this.seed = 0,
    this.clip = true,
  });

  final Topic topic;
  final BlobKind kind;
  final int seed;

  /// Sin recorte, la ilustración llena el rectángulo (cabeceras).
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(
      painter: _TopicPainter(pattern: topic.id, tint: AppColors.tint(topic.color), seed: seed),
      child: const SizedBox.expand(),
    );
    return Semantics(
      label: 'Ilustración de la temática ${topic.name}',
      excludeSemantics: true,
      child: clip
          ? ClipPath(
              clipper: BlobClipper(kind, seed: seed),
              child: art,
            )
          : art,
    );
  }
}

class _TopicPainter extends CustomPainter {
  _TopicPainter({required this.pattern, required this.tint, required this.seed});

  final String pattern;
  final Color tint;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final ink = Paint()..color = AppColors.tinta;
    final light = Paint()..color = AppColors.papel;
    final color = Paint()..color = tint;
    final rnd = math.Random(seed * 7919 + pattern.length);
    switch (pattern) {
      case 'misterio':
        // Noche: arcos concéntricos y estrellas.
        canvas.drawRect(rect, ink);
        final base = Offset(w * (0.35 + 0.3 * rnd.nextDouble()), h * 1.05);
        for (var i = 5; i >= 1; i--) {
          canvas.drawCircle(base, h * 0.17 * i, i.isOdd ? color : ink);
        }
        for (var i = 0; i < 14; i++) {
          canvas.drawCircle(
            Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.5),
            1 + rnd.nextDouble() * 1.6,
            light,
          );
        }
      case 'capas':
        // Estratos: bandas horizontales de alturas distintas.
        canvas.drawRect(rect, color);
        var y = h * 0.18;
        var k = 0;
        while (y < h) {
          final band = h * (0.06 + rnd.nextDouble() * 0.12);
          canvas.drawRect(Rect.fromLTWH(0, y, w, band), k.isEven ? ink : light);
          y += band + h * (0.04 + rnd.nextDouble() * 0.06);
          k++;
        }
      case 'amor-y-palabra':
        canvas.drawRect(rect, color);
        final r = math.min(w, h) * 0.32;
        canvas.drawCircle(Offset(w * 0.38, h * 0.52), r, ink);
        canvas.drawCircle(
          Offset(w * 0.62, h * 0.48),
          r,
          Paint()
            ..color = AppColors.papel
            ..blendMode = BlendMode.difference,
        );
      case 'oficios-y-sabores':
        canvas.drawRect(rect, color);
        final cell = math.max(w, h) / 6;
        for (var i = 0; i * cell < w; i++) {
          for (var j = 0; j * cell < h; j++) {
            if ((i + j + seed).isEven) {
              canvas.drawCircle(Offset(i * cell + cell / 2, j * cell + cell / 2), cell * 0.36, ink);
            }
          }
        }
      case 'temporada':
        canvas.drawRect(rect, color);
        final c = Offset(w * 0.5, h * 0.55);
        final rays = Paint()
          ..color = AppColors.tinta
          ..strokeWidth = math.min(w, h) * 0.035
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 12; i++) {
          final a = 2 * math.pi * i / 12;
          final r0 = math.min(w, h) * 0.26;
          final r1 = math.min(w, h) * 0.44;
          canvas.drawLine(
            c + Offset(math.cos(a) * r0, math.sin(a) * r0),
            c + Offset(math.cos(a) * r1, math.sin(a) * r1),
            rays,
          );
        }
        canvas.drawCircle(c, math.min(w, h) * 0.18, ink);
      case 'en-familia':
        canvas.drawRect(rect, color);
        final stroke = Paint()
          ..color = AppColors.tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * 0.06
          ..strokeJoin = StrokeJoin.round;
        for (var row = 0; row < 4; row++) {
          final path = Path();
          final y = h * (0.2 + row * 0.22);
          final step = w / 6;
          path.moveTo(-step, y);
          for (var i = 0; i < 9; i++) {
            path.lineTo(-step + step * (i + 0.5), y + (i.isEven ? -1 : 1) * h * 0.06);
          }
          canvas.drawPath(path, stroke);
        }
      default:
        canvas.drawRect(rect, color);
    }
  }

  @override
  bool shouldRepaint(_TopicPainter old) =>
      old.pattern != pattern || old.tint != tint || old.seed != seed;
}

/// Pegatina: etiqueta monoespaciada, un poco girada, con borde negro.
class Sticker extends StatelessWidget {
  const Sticker({
    super.key,
    required this.label,
    this.color = AppColors.papel,
    this.angle = -0.06,
    this.icon,
  });

  final String label;
  final Color color;
  final double angle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.tinta, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: AppColors.tinta),
              const SizedBox(width: 4),
            ],
            Text(
              label.toUpperCase(),
              style: monoLabel(color: AppColors.tinta, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pegatina del estado de una ruta.
class StatusSticker extends StatelessWidget {
  const StatusSticker(this.status, {super.key, this.angle = -0.06});

  final RouteStatus status;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      RouteStatus.available => (AppColors.lima, Icons.headphones),
      RouteStatus.preparing => (AppColors.amarillo, Icons.edit_note),
      RouteStatus.research => (AppColors.celeste, Icons.search),
      RouteStatus.idea => (AppColors.papel, Icons.lightbulb_outline),
    };
    return Sticker(label: status.label, color: color, icon: icon, angle: angle);
  }
}

/// Marca del estado de verificación de un lugar. La forma distingue el
/// estado sin depender del color.
class CheckBadge extends StatelessWidget {
  const CheckBadge(this.check, {super.key});

  final PlaceCheck check;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (check) {
      PlaceCheck.checked => (AppColors.lima, Icons.check),
      PlaceCheck.pending => (AppColors.amarillo, Icons.more_horiz),
      PlaceCheck.unknown => (AppColors.papel, Icons.question_mark),
    };
    return Semantics(
      label: check.label,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.tinta, width: 1.5),
        ),
        child: Icon(icon, size: 16, color: AppColors.tinta),
      ),
    );
  }
}

/// Fondo negro con retícula de puntos (modo recorrido y tarjetas oscuras).
class DotGrid extends StatelessWidget {
  const DotGrid({super.key, this.child, this.color = AppColors.noche, this.dot = AppColors.punto});

  final Widget? child;
  final Color color;
  final Color dot;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DotGridPainter(color: color, dot: dot),
      child: child ?? const SizedBox.expand(),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  _DotGridPainter({required this.color, required this.dot});

  final Color color;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final p = Paint()..color = dot;
    const gap = 18.0;
    for (var x = gap / 2; x < size.width; x += gap) {
      for (var y = gap / 2; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 1.2, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => old.color != color || old.dot != dot;
}

/// Una pestaña de la barra inferior: icono de contorno y relleno, y nombre.
class PopNavItem {
  const PopNavItem(this.icon, this.selectedIcon, this.label, {this.dot = false});

  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// Punto coral sobre el icono: hay algo nuevo dentro.
  final bool dot;
}

/// Barra inferior flotante en píldora. Todas las pestañas enseñan su nombre;
/// la elegida se rellena, con el icono relleno y el nombre en negrita. Con
/// el texto del sistema muy grande, los nombres se encogen en vez de
/// cortarse.
class PopNavBar extends StatelessWidget {
  const PopNavBar({super.key, required this.items, required this.selected, required this.onSelect});

  final List<PopNavItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: context.card,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: context.ink, width: 1.5),
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavItem(
                      item: items[i],
                      selected: i == selected,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.item, required this.selected, required this.onTap});

  final PopNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onChosen : context.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: item.dot ? '${item.label}, con novedades' : item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? context.chosen : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? context.chosenEdge : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(selected ? item.selectedIcon : item.icon, color: fg, size: 24),
                  if (item.dot)
                    Positioned(
                      right: -4,
                      top: -2,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.tinta, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: AppFonts.text,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 13,
                    height: 1.1,
                    color: fg,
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
