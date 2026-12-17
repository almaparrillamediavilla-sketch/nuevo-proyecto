import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/app_state.dart';
import '../../core/maps/city_map.dart';
import '../../core/routing/route_plan.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/street_map.dart';
import '../../core/ui/theme.dart';

/// El mapa de calles de la ciudad de la ruta, si lo hay.
CityMap? streetMapFor(BuildContext context, RoutePlan plan) {
  final places = AppScope.of(context).places;
  for (final s in plan.stops) {
    if (places.mapOf(s.stop.id) case final map?) return map;
  }
  return null;
}

/// La ruta en un mapa: con el mapa de calles de la ciudad, el camino a pie
/// por las calles ([StreetMapView]); sin él, un plano esquemático con cada
/// parada en su sitio aproximado y una línea en el orden del recorrido.
class RoutePlanView extends StatefulWidget {
  const RoutePlanView({super.key, required this.plan, this.compact = false});

  final RoutePlan plan;

  /// Pequeño, sin escala ni norte (en la ficha y en la propuesta).
  final bool compact;

  @override
  State<RoutePlanView> createState() => _RoutePlanViewState();
}

/// El plano grande dibuja el camino al abrirse, de la primera parada a la
/// última, a ritmo de paseo; cada parada aparece cuando el trazo llega a
/// ella. El pequeño sale ya dibujado.
class _RoutePlanViewState extends State<RoutePlanView> with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: Motion.draw,
    value: widget.compact ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_draw.value == 0 && !_draw.isAnimating) {
      if (Motion.reduced(context)) {
        _draw.value = 1;
      } else {
        _draw.forward();
      }
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  MapDrawing? _drawing;
  RoutePlan? _drawingOf;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final compact = widget.compact;
    if (streetMapFor(context, plan) case final map?) {
      if (_drawingOf != plan) {
        _drawing = MapDrawing.of(plan, map);
        _drawingOf = plan;
      }
      return LayoutBuilder(
        builder: (context, box) => StreetMapView(
          map: map,
          drawing: _drawing!,
          compact: compact,
          interactive: !compact,
          height: compact ? 170 : math.min(box.maxWidth * 1.1, 480),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final colors = _PlanColors(
      paper: context.card,
      grid: scheme.outlineVariant,
      ink: context.ink,
      stop: scheme.primary,
      onStop: scheme.onPrimary,
    );
    final font = Theme.of(context).textTheme.labelSmall!;
    final numbers = Theme.of(context).textTheme.titleSmall!;
    final located = plan.stops.where((s) => s.point != null).length;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final layout = _Layout(plan);
        final h = compact ? 170.0 : (w * layout.aspect).clamp(w * 0.62, w * 0.95);
        return Semantics(
          label: 'Plano de la ruta: $located paradas, unidas en el orden del recorrido',
          child: AnimatedBuilder(
            animation: _draw,
            builder: (context, _) => CustomPaint(
              size: Size(w, h),
              painter: _PlanPainter(
                layout: layout,
                colors: colors,
                font: font,
                numbers: numbers,
                compact: compact,
                progress: Motion.drawCurve.transform(_draw.value),
              ),
            ),
          ),
        );
      },
    );
  }
}

@immutable
class _PlanColors {
  const _PlanColors({
    required this.paper,
    required this.grid,
    required this.ink,
    required this.stop,
    required this.onStop,
  });

  final Color paper, grid, ink, stop, onStop;

  @override
  bool operator ==(Object other) =>
      other is _PlanColors &&
      other.paper == paper &&
      other.grid == grid &&
      other.ink == ink &&
      other.stop == stop &&
      other.onStop == onStop;

  @override
  int get hashCode => Object.hash(paper, grid, ink, stop, onStop);
}

/// Los puntos en metros sobre un plano local (x al este, y al sur).
class _Layout {
  _Layout(this.plan) {
    final geo = [?plan.start, for (final s in plan.stops) ?s.point];
    if (geo.isEmpty) return;
    final lat0 = geo.map((p) => p.latitude).reduce((a, b) => a + b) / geo.length;
    final lon0 = geo.map((p) => p.longitude).reduce((a, b) => a + b) / geo.length;
    final k = math.cos(lat0 * math.pi / 180);
    Offset local(double lat, double lon) =>
        Offset((lon - lon0) * k * _metersPerDegree, (lat0 - lat) * _metersPerDegree);
    if (plan.start case final s?) start = local(s.latitude, s.longitude);
    for (final (i, s) in plan.stops.indexed) {
      if (s.point case final p?) stops[i] = local(p.latitude, p.longitude);
    }
    final all = [?start, ...stops.values];
    var left = all.map((o) => o.dx).reduce(math.min);
    var right = all.map((o) => o.dx).reduce(math.max);
    var top = all.map((o) => o.dy).reduce(math.min);
    var bottom = all.map((o) => o.dy).reduce(math.max);
    // Un mínimo de 150 m por lado, para que una ruta muy corta no se estire.
    if (right - left < 150) (left, right) = ((left + right) / 2 - 75, (left + right) / 2 + 75);
    if (bottom - top < 150) (top, bottom) = ((top + bottom) / 2 - 75, (top + bottom) / 2 + 75);
    bounds = Rect.fromLTRB(left, top, right, bottom);
  }

  static const _metersPerDegree = 111320.0;

  final RoutePlan plan;
  Offset? start;

  /// Índice de la parada en [RoutePlan.stops] → su punto.
  final stops = <int, Offset>{};
  Rect bounds = Rect.zero;

  bool get isEmpty => stops.isEmpty;

  /// Alto entre ancho del recuadro.
  double get aspect => bounds.width == 0 ? 1 : bounds.height / bounds.width;
}

class _PlanPainter extends CustomPainter {
  _PlanPainter({
    required this.layout,
    required this.colors,
    required this.font,
    required this.numbers,
    required this.compact,
    this.progress = 1,
  });

  /// Cuánto del camino está dibujado, de 0 a 1.
  final double progress;

  final _Layout layout;
  final _PlanColors colors;

  /// Letra de la escala y el norte; la de los números de parada.
  final TextStyle font, numbers;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    _grid(canvas, size);
    if (layout.isEmpty) return;
    // Con muchas paradas, círculos algo más pequeños para que no se pisen.
    final many = layout.stops.length > 10;
    final r = compact ? (many ? 9.5 : 11.0) : (many ? 12.0 : 14.0);
    final pad = r + (compact ? 8 : 14);
    // Arriba, el norte; abajo, la escala.
    final topExtra = compact ? 0.0 : 22.0;
    final bottomExtra = compact ? 0.0 : 22.0;
    final area = Rect.fromLTRB(
      pad,
      pad + topExtra,
      size.width - pad,
      size.height - pad - bottomExtra,
    );
    final b = layout.bounds;
    final scale = math.min(area.width / b.width, area.height / b.height);
    final origin = area.center - Offset(b.width * scale, b.height * scale) / 2;
    Offset toCanvas(Offset m) => origin + (m - b.topLeft) * scale;

    // Paradas muy juntas: se separan un poco para que se lean los números.
    final keys = [-1, ...layout.stops.keys];
    final at = <int, Offset>{
      if (layout.start case final s?) -1: toCanvas(s),
      for (final e in layout.stops.entries) e.key: toCanvas(e.value),
    };
    _spread(at, keys.where(at.containsKey).toList(), 2 * r + 3, area);

    // El camino, en el orden del recorrido.
    final order = [for (final k in layout.stops.keys) at[k]!];
    final halo = Paint()
      ..color = colors.paper
      ..strokeWidth = compact ? 6 : 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final line = Paint()
      ..color = colors.ink
      ..strokeWidth = compact ? 2.5 : 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Longitud del camino hasta cada parada, para dibujarlo poco a poco.
    final reach = <double>[0];
    for (var i = 1; i < order.length; i++) {
      reach.add(reach.last + (order[i] - order[i - 1]).distance);
    }
    final drawn = reach.last * progress;
    final path = partialPath(Path()..addPolygon(order, false), progress);
    canvas
      ..drawPath(path, halo)
      ..drawPath(path, line);
    if (at[-1] case final s? when progress > 0) {
      _dashed(canvas, s, order.first, line..strokeWidth = compact ? 2 : 2.5);
      canvas
        ..drawCircle(s, r * 0.55, Paint()..color = colors.paper)
        ..drawCircle(
          s,
          r * 0.55,
          Paint()
            ..color = colors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }

    // Las paradas, de la última a la primera para que la 1 quede encima.
    final keysInOrder = layout.stops.keys.toList();
    for (var i = keysInOrder.length - 1; i >= 0; i--) {
      final k = keysInOrder[i];
      final stop = layout.plan.stops[k].stop;
      final c = at[k]!;
      // Cada parada aparece, con un pequeño rebote, cuando llega el trazo.
      final pop = progress >= 1 ? 1.0 : ((drawn - reach[i]) / (r * 4) + 0.35).clamp(0.0, 1.0);
      if (pop == 0) continue;
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(Curves.easeOutBack.transform(pop))
        ..translate(-c.dx, -c.dy);
      final fill = stop.optional ? colors.paper : colors.stop;
      canvas
        ..drawCircle(c, r, Paint()..color = fill)
        ..drawCircle(
          c,
          r,
          Paint()
            ..color = colors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      _text(
        canvas,
        '${stop.number}',
        c,
        numbers.copyWith(
          fontSize: r * 0.95,
          fontWeight: FontWeight.w700,
          color: stop.optional ? colors.ink : colors.onStop,
          height: 1,
        ),
      );
      canvas.restore();
    }

    if (!compact) {
      _scaleBar(canvas, size, scale);
      _north(canvas, size);
    }
  }

  void _grid(Canvas canvas, Size size) {
    final p = Paint()
      ..color = colors.grid.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  static void _spread(Map<int, Offset> at, List<int> keys, double min, Rect area) {
    for (var round = 0; round < 40; round++) {
      var moved = false;
      for (var i = 0; i < keys.length; i++) {
        for (var j = i + 1; j < keys.length; j++) {
          final a = at[keys[i]]!, b = at[keys[j]]!;
          var d = b - a;
          final dist = d.distance;
          if (dist >= min) continue;
          // Encima del todo: se separan en una dirección fija por pareja.
          if (dist < 0.01) d = Offset.fromDirection(j * 2.4);
          final push = d / d.distance * ((min - dist) / 2 + 0.5);
          at[keys[i]] = _clamp(a - push, area);
          at[keys[j]] = _clamp(b + push, area);
          moved = true;
        }
      }
      if (!moved) return;
    }
  }

  static Offset _clamp(Offset o, Rect area) =>
      Offset(o.dx.clamp(area.left, area.right), o.dy.clamp(area.top, area.bottom));

  static void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final d = b - a;
    final length = d.distance;
    if (length == 0) return;
    final u = d / length;
    for (var t = 0.0; t < length; t += 10) {
      canvas.drawLine(a + u * t, a + u * math.min(t + 5, length), paint);
    }
  }

  void _text(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  /// Escala en línea recta: la de las distancias del plano.
  void _scaleBar(Canvas canvas, Size size, double pxPerMeter) {
    const nice = [20, 50, 100, 200, 250, 500, 1000, 2000, 5000];
    final meters = nice.lastWhere(
      (m) => m * pxPerMeter <= size.width * 0.3,
      orElse: () => nice.first,
    );
    final w = meters * pxPerMeter;
    final y = size.height - 12;
    const x = 14.0;
    final p = Paint()
      ..color = colors.ink
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.square;
    canvas
      ..drawLine(Offset(x, y), Offset(x + w, y), p)
      ..drawLine(Offset(x, y - 5), Offset(x, y), p)
      ..drawLine(Offset(x + w, y - 5), Offset(x + w, y), p);
    final label = TextPainter(
      text: TextSpan(
        text: meters >= 1000 ? '${meters ~/ 1000} km' : '$meters m',
        style: font.copyWith(color: colors.ink, fontSize: 12, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(x + w + 6, y - label.height / 2 - 1));
  }

  void _north(Canvas canvas, Size size) {
    final c = Offset(size.width - 20, 24);
    final arrow = Path()
      ..moveTo(c.dx, c.dy - 12)
      ..lineTo(c.dx + 6, c.dy + 2)
      ..lineTo(c.dx, c.dy - 2)
      ..lineTo(c.dx - 6, c.dy + 2)
      ..close();
    canvas.drawPath(arrow, Paint()..color = colors.ink);
    _text(
      canvas,
      'N',
      c + const Offset(0, 12),
      font.copyWith(color: colors.ink, fontSize: 12, fontWeight: FontWeight.w700, height: 1),
    );
  }

  @override
  bool shouldRepaint(_PlanPainter old) =>
      old.layout.plan != layout.plan ||
      old.colors != colors ||
      old.font != font ||
      old.numbers != numbers ||
      old.compact != compact ||
      old.progress != progress;
}
