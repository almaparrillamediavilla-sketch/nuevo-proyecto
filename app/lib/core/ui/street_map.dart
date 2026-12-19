import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

import '../maps/city_map.dart';
import '../routing/route_plan.dart';
import 'motion.dart';
import 'theme.dart';

/// Una parada (o varias en el mismo sitio) en el mapa.
class MapMarker {
  const MapMarker({
    required this.label,
    required this.at,
    required this.optional,
    required this.reach,
  });

  /// «3», «1–4» o «2·5».
  final String label;
  final MapXY at;
  final bool optional;

  /// Metros de camino dibujado a partir de los cuales aparece.
  final double reach;
}

/// Un tramo de la ruta: por las calles o, si no hay camino, en línea recta.
class MapLeg {
  const MapLeg(this.points, {required this.street});

  final List<MapXY> points;
  final bool street;
}

/// Lo que se dibuja de una ruta encima del mapa: el camino por las calles,
/// las paradas numeradas y la salida. O, con [MapDrawing.places], los
/// lugares de una ciudad, como puntos.
class MapDrawing {
  MapDrawing._({
    required this.legs,
    required this.markers,
    required this.links,
    required this.start,
    required this.bounds,
    this.isPlaces = false,
  });

  /// Los lugares de una ciudad, uno por punto, sin camino. Con [here], dónde
  /// está el móvil ahora (no se guarda). Encuadra los del centro: los que
  /// quedan a más de 3 km se ven alejando el mapa.
  factory MapDrawing.places(List<GeoPoint> points, CityMap map, {GeoPoint? here}) {
    final at = [for (final p in points) map.project(p)];
    final markers = [for (final p in at) MapMarker(label: '', at: p, optional: false, reach: 0)];
    MapBox bounds = map.areas.first;
    if (at.isNotEmpty) {
      double median(Iterable<double> v) => (v.toList()..sort())[v.length ~/ 2];
      final mid = (x: median(at.map((p) => p.x)), y: median(at.map((p) => p.y)));
      final core = at.where((p) => _d(p, mid) <= 3000);
      bounds = MapBox.around(core.isEmpty ? at : core, minSide: 400);
    }
    return MapDrawing._(
      legs: const [],
      markers: markers,
      links: const [],
      start: here != null && map.covers(here) ? map.project(here) : null,
      bounds: bounds,
      isPlaces: true,
    );
  }

  /// Calcula en el móvil el camino por las calles entre cada parada y la
  /// siguiente (y desde la salida, si está dentro del mapa).
  factory MapDrawing.of(RoutePlan plan, CityMap map) {
    final legs = <MapLeg>[];
    final links = <(MapXY, MapXY)>[];
    final reachOf = <int, double>{};
    var walked = 0.0;
    final start = plan.start == null ? null : map.project(plan.start!);
    var previous = plan.start;
    for (final (i, s) in plan.stops.indexed) {
      final point = s.point;
      if (point == null) continue;
      if (previous != null) {
        final path = map.covers(previous) && map.covers(point) ? map.route(previous, point) : null;
        final a = map.project(previous), b = map.project(point);
        final pts = path?.points ?? [a, b];
        legs.add(MapLeg(pts, street: path != null));
        walked += _length(pts);
        if (path != null) {
          // De la parada (o la salida) a la calle, si está algo apartada.
          if (_d(a, pts.first) > 8) links.add((a, pts.first));
          if (_d(b, pts.last) > 8) links.add((b, pts.last));
        }
      }
      reachOf[i] = walked;
      previous = point;
    }
    // Paradas en el mismo sitio: un solo círculo con todos sus números.
    final groups = <(int, int), List<int>>{};
    for (final i in reachOf.keys) {
      final p = map.project(plan.stops[i].point!);
      groups.putIfAbsent(((p.x / 4).round(), (p.y / 4).round()), () => []).add(i);
    }
    final markers = [
      for (final g in groups.values)
        MapMarker(
          label: _label([for (final i in g) plan.stops[i].stop.number]),
          at: map.project(plan.stops[g.first].point!),
          optional: g.every((i) => plan.stops[i].stop.optional),
          reach: reachOf[g.first]!,
        ),
    ];
    final all = [?start, for (final m in markers) m.at, for (final l in legs) ...l.points];
    return MapDrawing._(
      legs: legs,
      markers: markers,
      links: links,
      start: start,
      bounds: all.isEmpty ? map.areas.first : MapBox.around(all, minSide: 260),
    );
  }

  final List<MapLeg> legs;
  final List<MapMarker> markers;

  /// Líneas de puntos de una parada a la calle por la que se llega.
  final List<(MapXY, MapXY)> links;
  final MapXY? start;
  final MapBox bounds;

  /// Lugares de una ciudad, no una ruta: cambia lo que se dice del mapa.
  final bool isPlaces;

  late final double length = legs.fold(0.0, (m, l) => m + _length(l.points));

  static String _label(List<int> numbers) {
    numbers.sort();
    if (numbers.length == 1) return '${numbers.first}';
    final consecutive = numbers.last - numbers.first == numbers.length - 1;
    return consecutive ? '${numbers.first}–${numbers.last}' : numbers.join('·');
  }

  static double _length(List<MapXY> pts) {
    var m = 0.0;
    for (var i = 1; i < pts.length; i++) {
      m += _d(pts[i - 1], pts[i]);
    }
    return m;
  }

  static double _d(MapXY a, MapXY b) =>
      math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));
}

/// Mapa de calles con la ruta encima. Se dibuja en el móvil con el mapa de
/// la ciudad ([CityMap]), sin conexión ni servicios de mapas.
///
/// Con [interactive], se mueve con un dedo, se amplía pellizcando o con dos
/// toques, y tiene botones para centrar la ruta y verla a pantalla completa.
class StreetMapView extends StatefulWidget {
  const StreetMapView({
    super.key,
    required this.map,
    required this.drawing,
    this.interactive = false,
    this.compact = false,
    this.height,
    this.animate = true,
    this.fullscreen = false,
    this.markerRadius,
    this.onMarkerTap,
  });

  final CityMap map;
  final MapDrawing drawing;
  final bool interactive;

  /// Radio de los círculos; sin él, el de siempre.
  final double? markerRadius;

  /// Al tocar un círculo, su posición en `drawing.markers`.
  final ValueChanged<int>? onMarkerTap;

  /// Pequeño (ficha y propuesta): círculos más pequeños, sin escala.
  final bool compact;

  /// Alto; sin él, el que deje el padre.
  final double? height;

  /// Dibujar el camino poco a poco al abrirse.
  final bool animate;

  /// Ya está a pantalla completa: sin el botón de ampliar.
  final bool fullscreen;

  @override
  State<StreetMapView> createState() => _StreetMapViewState();
}

class _StreetMapViewState extends State<StreetMapView> with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: Motion.draw,
    value: widget.animate ? 0 : 1,
  );

  /// Centro del mapa en la pantalla y píxeles por metro. `null` hasta saber
  /// el tamaño: entonces se encuadra la ruta.
  MapXY? _center;
  double? _scale;
  Size _size = Size.zero;
  bool _moved = false;

  // Al empezar un gesto.
  MapXY? _startCenter;
  double? _startScale;
  Offset _startFocal = Offset.zero;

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
  void didUpdateWidget(covariant StreetMapView old) {
    super.didUpdateWidget(old);
    // Si cambia lo que hay que encuadrar (p. ej. al buscar), se vuelve a
    // encuadrar.
    final a = old.drawing.bounds, b = widget.drawing.bounds;
    final same = a.left == b.left && a.right == b.right && a.bottom == b.bottom && a.top == b.top;
    if (!same && _size != Size.zero) {
      final f = _fit(_size);
      _center = f.center;
      _scale = f.scale;
      _moved = false;
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  double get _markerRadius => widget.markerRadius ?? (widget.compact ? 11 : 14);

  /// El círculo más cercano a [pos], si cae encima o casi.
  int? _markerAt(Offset pos, Size size) {
    int? best;
    var bestDistance = double.infinity;
    for (final (i, m) in widget.drawing.markers.indexed) {
      final c = Offset(
        (m.at.x - _center!.x) * _scale! + size.width / 2,
        (_center!.y - m.at.y) * _scale! + size.height / 2,
      );
      final d = (c - pos).distance;
      if (d < bestDistance) {
        best = i;
        bestDistance = d;
      }
    }
    return bestDistance <= _markerRadius + 16 ? best : null;
  }

  void _tapAt(Offset pos, Size size) {
    final i = _markerAt(pos, size);
    if (i != null) widget.onMarkerTap!(i);
  }

  ({MapXY center, double scale}) _fit(Size size) {
    final b = widget.drawing.bounds;
    final pad = _markerRadius * 2 + (widget.compact ? 6 : 18);
    final w = math.max(40.0, size.width - 2 * pad);
    final h = math.max(40.0, size.height - 2 * pad - (widget.compact ? 0 : 20));
    return (center: b.center, scale: math.min(w / b.width, h / b.height));
  }

  void _recenter() => setState(() {
    final f = _fit(_size);
    _center = f.center;
    _scale = f.scale;
    _moved = false;
  });

  double get _minScale => _fit(_size).scale * 0.35;
  static const _maxScale = 8.0;

  void _zoomAt(Offset focal, double factor) {
    final s0 = _scale!, s1 = (s0 * factor).clamp(_minScale, _maxScale);
    final c = _center!;
    // El punto bajo el dedo se queda en su sitio.
    final fx = focal.dx - _size.width / 2, fy = focal.dy - _size.height / 2;
    final wx = c.x + fx / s0, wy = c.y - fy / s0;
    setState(() {
      _scale = s1;
      _center = _clampCenter((x: wx - fx / s1, y: wy + fy / s1));
      _moved = true;
    });
  }

  MapXY _clampCenter(MapXY c) {
    final areas = widget.map.areas;
    final l = areas.map((a) => a.left).reduce(math.min);
    final r = areas.map((a) => a.right).reduce(math.max);
    final b = areas.map((a) => a.bottom).reduce(math.min);
    final t = areas.map((a) => a.top).reduce(math.max);
    return (x: c.x.clamp(l, r), y: c.y.clamp(b, t));
  }

  Future<void> _openFullscreen() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _FullscreenMap(
        map: widget.map,
        drawing: widget.drawing,
        markerRadius: widget.markerRadius,
        onMarkerTap: widget.onMarkerTap,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final palette = MapPalette.of(context);
    final numbers = Theme.of(context).textTheme.titleSmall!;
    final small = Theme.of(context).textTheme.labelSmall!;
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, widget.height ?? box.maxHeight);
        if (size != _size) {
          _size = size;
          if (!_moved || _center == null) {
            final f = _fit(size);
            _center = f.center;
            _scale = f.scale;
          }
        }
        final count = widget.drawing.markers.length;
        Widget map = AnimatedBuilder(
          animation: _draw,
          builder: (context, _) => CustomPaint(
            size: size,
            painter: _StreetMapPainter(
              map: widget.map,
              drawing: widget.drawing,
              center: _center!,
              scale: _scale!,
              palette: palette,
              numbers: numbers,
              small: small,
              radius: _markerRadius,
              compact: widget.compact,
              progress: Motion.drawCurve.transform(_draw.value),
            ),
          ),
        );
        if (widget.interactive) {
          map = GestureDetector(
            onScaleStart: (d) {
              _startCenter = _center;
              _startScale = _scale;
              _startFocal = d.localFocalPoint;
            },
            onScaleUpdate: (d) {
              final s = (_startScale! * d.scale).clamp(_minScale, _maxScale);
              final c0 = _startCenter!;
              // El punto que estaba bajo los dedos al empezar sigue debajo.
              final fx0 = _startFocal.dx - size.width / 2, fy0 = _startFocal.dy - size.height / 2;
              final wx = c0.x + fx0 / _startScale!, wy = c0.y - fy0 / _startScale!;
              final fx = d.localFocalPoint.dx - size.width / 2;
              final fy = d.localFocalPoint.dy - size.height / 2;
              setState(() {
                _scale = s;
                _center = _clampCenter((x: wx - fx / s, y: wy + fy / s));
                _moved = true;
              });
            },
            onDoubleTapDown: (d) => _startFocal = d.localPosition,
            onDoubleTap: () => _zoomAt(_startFocal, 2),
            onTapUp: widget.onMarkerTap == null ? null : (d) => _tapAt(d.localPosition, size),
            child: map,
          );
        } else if (widget.onMarkerTap != null) {
          map = GestureDetector(onTapUp: (d) => _tapAt(d.localPosition, size), child: map);
        }
        final places = widget.drawing.isPlaces;
        return SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            children: [
              Semantics(
                label: places
                    ? 'Mapa con $count lugares. Debajo están en una lista.'
                    : count == 1
                    ? 'Mapa de la ruta: todas las paradas en el mismo lugar'
                    : 'Mapa de la ruta: $count paradas, unidas por las calles en el orden del recorrido',
                child: ClipRect(child: map),
              ),
              Positioned(
                right: 6,
                bottom: 6,
                child: _Attribution(text: '© OpenStreetMap', palette: palette),
              ),
              if (widget.interactive)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Column(
                    children: [
                      if (!widget.fullscreen)
                        _MapButton(
                          icon: Icons.open_in_full,
                          tooltip: 'Ver el mapa a pantalla completa',
                          onTap: _openFullscreen,
                        ),
                      if (_moved) ...[
                        const SizedBox(height: 8),
                        _MapButton(
                          icon: Icons.center_focus_strong,
                          tooltip: places
                              ? 'Volver a ver todos los lugares'
                              : 'Volver a ver toda la ruta',
                          onTap: _recenter,
                        ),
                      ],
                      const SizedBox(height: 8),
                      _MapButton(
                        icon: Icons.add,
                        tooltip: 'Acercar',
                        onTap: () => _zoomAt(size.center(Offset.zero), 1.6),
                      ),
                      const SizedBox(height: 8),
                      _MapButton(
                        icon: Icons.remove,
                        tooltip: 'Alejar',
                        onTap: () => _zoomAt(size.center(Offset.zero), 1 / 1.6),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FullscreenMap extends StatelessWidget {
  const _FullscreenMap({
    required this.map,
    required this.drawing,
    this.markerRadius,
    this.onMarkerTap,
  });

  final CityMap map;
  final MapDrawing drawing;
  final double? markerRadius;
  final ValueChanged<int>? onMarkerTap;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        drawing.isPlaces ? 'MAPA DE LOS LUGARES' : 'MAPA DE LA RUTA',
        style: monoLabel(size: 12, color: context.ink, weight: FontWeight.w700),
      ),
    ),
    body: SafeArea(
      top: false,
      child: StreetMapView(
        map: map,
        drawing: drawing,
        interactive: true,
        animate: false,
        fullscreen: true,
        markerRadius: markerRadius,
        onMarkerTap: onMarkerTap,
      ),
    ),
  );
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: context.card,
      shape: CircleBorder(side: BorderSide(color: context.ink, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(icon, size: 22, color: context.ink, semanticLabel: tooltip),
        ),
      ),
    ),
  );
}

class _Attribution extends StatelessWidget {
  const _Attribution({required this.text, required this.palette});

  final String text;
  final MapPalette palette;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: palette.land.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 10, color: palette.ink, height: 1.2),
      textScaler: TextScaler.noScaling,
    ),
  );
}

/// Colores del mapa, con los de la app: rosa y papel en claro, noche en
/// oscuro; la ruta, lila con filo de tinta, como los botones.
@immutable
class MapPalette {
  const MapPalette({
    required this.land,
    required this.buildings,
    required this.green,
    required this.water,
    required this.plaza,
    required this.street,
    required this.casing,
    required this.route,
    required this.routeEdge,
    required this.ink,
    required this.marker,
    required this.onMarker,
    required this.paper,
  });

  factory MapPalette.of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = MapPalette(
    land: Color(0xFFFCEDF6),
    buildings: Color(0xFFF2D2E6),
    green: Color(0xFFC9EFD8),
    water: Color(0xFFB8E3FF),
    plaza: Color(0xFFFFF7FB),
    street: AppColors.papel,
    casing: Color(0xFFE6BCD7),
    route: AppColors.lila,
    routeEdge: AppColors.tinta,
    ink: AppColors.tinta,
    marker: AppColors.lila,
    onMarker: AppColors.tinta,
    paper: AppColors.papel,
  );

  static const dark = MapPalette(
    land: AppColors.nocheAlta,
    buildings: Color(0xFF292429),
    green: Color(0xFF1D3326),
    water: Color(0xFF173246),
    plaza: Color(0xFF2E2A2D),
    street: Color(0xFF45404A),
    casing: Color(0xFF151315),
    route: AppColors.lila,
    routeEdge: AppColors.noche,
    ink: AppColors.claro,
    marker: AppColors.lila,
    onMarker: AppColors.noche,
    paper: AppColors.nocheAlta,
  );

  final Color land, buildings, green, water, plaza, street, casing;
  final Color route, routeEdge, ink, marker, onMarker, paper;

  @override
  bool operator ==(Object other) => other is MapPalette && other.land == land && other.ink == ink;

  @override
  int get hashCode => Object.hash(land, ink);
}

/// Los caminos del fondo, hechos una vez por mapa.
class _Layers {
  _Layers(CityMap map)
    : water = _polygons(map.water),
      green = _polygons(map.green),
      plazas = _polygons(map.plazas),
      buildings = _rings(map.buildings) {
    for (final e in map.edges) {
      if (e.kind == StreetKind.hidden) continue;
      _line(streets.putIfAbsent(e.kind, Path.new), e.points);
    }
    for (final l in map.lines) {
      _line(streets.putIfAbsent(l.kind, Path.new), l.points);
    }
  }

  static final _cache = Expando<_Layers>();
  static _Layers of(CityMap map) => _cache[map] ??= _Layers(map);

  final Path water, green, plazas, buildings;
  final streets = <StreetKind, Path>{};

  static Path _polygons(List<List<Float64List>> polys) {
    final p = Path()..fillType = PathFillType.evenOdd;
    for (final poly in polys) {
      for (final ring in poly) {
        _ring(p, ring);
      }
    }
    return p;
  }

  static Path _rings(List<Float64List> rings) {
    final p = Path();
    for (final r in rings) {
      _ring(p, r);
    }
    return p;
  }

  static void _ring(Path p, Float64List r) {
    if (r.length < 6) return;
    p.moveTo(r[0], r[1]);
    for (var i = 2; i < r.length; i += 2) {
      p.lineTo(r[i], r[i + 1]);
    }
    p.close();
  }

  static void _line(Path p, Float64List pts) {
    if (pts.length < 4) return;
    p.moveTo(pts[0], pts[1]);
    for (var i = 2; i < pts.length; i += 2) {
      p.lineTo(pts[i], pts[i + 1]);
    }
  }
}

class _StreetMapPainter extends CustomPainter {
  _StreetMapPainter({
    required this.map,
    required this.drawing,
    required this.center,
    required this.scale,
    required this.palette,
    required this.numbers,
    required this.small,
    required this.radius,
    required this.compact,
    required this.progress,
  });

  final CityMap map;
  final MapDrawing drawing;
  final MapXY center;

  /// Píxeles por metro.
  final double scale;
  final MapPalette palette;
  final TextStyle numbers, small;
  final double radius;
  final bool compact;
  final double progress;

  /// Ancho real de cada tipo de calle (m) y mínimo en pantalla (px).
  static const _widths = {
    StreetKind.major: (10.0, 2.6),
    StreetKind.street: (6.0, 1.8),
    StreetKind.pedestrian: (4.5, 1.4),
    StreetKind.steps: (3.0, 1.1),
  };

  Offset _screen(MapXY p, Size size) =>
      Offset((p.x - center.x) * scale + size.width / 2, (center.y - p.y) * scale + size.height / 2);

  @override
  void paint(Canvas canvas, Size size) {
    final layers = _Layers.of(map);
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.land);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale, -scale)
      ..translate(-center.x, -center.y);
    final fill = Paint()..isAntiAlias = true;
    canvas
      ..drawPath(layers.green, fill..color = palette.green)
      ..drawPath(layers.water, fill..color = palette.water)
      ..drawPath(layers.plazas, fill..color = palette.plaza)
      ..drawPath(layers.buildings, fill..color = palette.buildings);
    final px = 1 / scale;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Primero el filo de todas las calles; luego las calles, para que los
    // cruces queden limpios.
    final order = [StreetKind.steps, StreetKind.pedestrian, StreetKind.street, StreetKind.major];
    for (final k in order) {
      final path = layers.streets[k];
      if (path == null) continue;
      final (meters, minPx) = _widths[k]!;
      canvas.drawPath(path, stroke(palette.casing, math.max(meters, minPx * px) + 1.4 * px));
    }
    for (final k in order) {
      final path = layers.streets[k];
      if (path == null) continue;
      final (meters, minPx) = _widths[k]!;
      canvas.drawPath(path, stroke(palette.street, math.max(meters, minPx * px)));
    }

    // La ruta, por las calles; en línea recta y a trazos donde no hay camino.
    final drawn = drawing.length * progress;
    var left = drawn;
    final routeEdge = stroke(palette.routeEdge, (compact ? 6.5 : 8.5) * px);
    final routeFill = stroke(palette.route, (compact ? 4 : 5.5) * px);
    final street = Path();
    final dashed = <(MapXY, MapXY)>[];
    for (final leg in drawing.legs) {
      if (left <= 0) break;
      final pts = leg.points;
      if (!leg.street) {
        final a = pts.first, b = pts.last;
        final d = MapDrawing._d(a, b);
        final t = d == 0 ? 1.0 : math.min(1.0, left / d);
        dashed.add((a, (x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)));
        left -= d;
        continue;
      }
      street.moveTo(pts.first.x, pts.first.y);
      for (var i = 1; i < pts.length && left > 0; i++) {
        final d = MapDrawing._d(pts[i - 1], pts[i]);
        if (d <= left) {
          street.lineTo(pts[i].x, pts[i].y);
        } else {
          final t = left / d;
          street.lineTo(
            pts[i - 1].x + (pts[i].x - pts[i - 1].x) * t,
            pts[i - 1].y + (pts[i].y - pts[i - 1].y) * t,
          );
        }
        left -= d;
      }
    }
    canvas
      ..drawPath(street, routeEdge)
      ..drawPath(street, routeFill);
    canvas.restore();

    final dash = stroke(palette.routeEdge, compact ? 2 : 2.5)..strokeCap = StrokeCap.butt;
    for (final (a, b) in dashed) {
      _dashed(canvas, _screen(a, size), _screen(b, size), dash, 9, 6);
    }
    if (progress >= 1) {
      final dots = stroke(palette.routeEdge, 2);
      for (final (a, b) in drawing.links) {
        _dashed(canvas, _screen(a, size), _screen(b, size), dots, 2, 4);
      }
    }

    if (drawing.start case final s? when progress > 0) {
      final c = _screen(s, size);
      final r = radius * 0.6;
      canvas
        ..drawCircle(c, r, Paint()..color = palette.paper)
        ..drawCircle(c, r, stroke(palette.ink, 3));
    }

    // Las paradas, de la última a la primera para que la 1 quede encima.
    for (final m in drawing.markers.reversed) {
      final pop = progress >= 1
          ? 1.0
          : ((drawn - m.reach) / math.max(1, drawing.length * 0.05) + 0.35).clamp(0.0, 1.0);
      if (pop == 0) continue;
      final c = _screen(m.at, size);
      final tp = TextPainter(
        text: TextSpan(
          text: m.label,
          style: numbers.copyWith(
            fontSize: radius * 0.95,
            fontWeight: FontWeight.w700,
            color: m.optional ? palette.ink : palette.onMarker,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      final w = math.max(2 * radius, tp.width + radius);
      final shape = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: w, height: 2 * radius),
        Radius.circular(radius),
      );
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(Curves.easeOutBack.transform(pop))
        ..translate(-c.dx, -c.dy)
        ..drawRRect(shape, Paint()..color = m.optional ? palette.paper : palette.marker)
        ..drawRRect(shape, stroke(palette.ink, 2));
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      canvas.restore();
    }

    if (!compact) _scaleBar(canvas, size);
  }

  static void _dashed(Canvas canvas, Offset a, Offset b, Paint paint, double on, double off) {
    final d = b - a;
    final length = d.distance;
    if (length == 0) return;
    final u = d / length;
    for (var t = 0.0; t < length; t += on + off) {
      canvas.drawLine(a + u * t, a + u * math.min(t + on, length), paint);
    }
  }

  void _scaleBar(Canvas canvas, Size size) {
    const nice = [10, 20, 50, 100, 200, 250, 500, 1000, 2000, 5000];
    final meters = nice.lastWhere((m) => m * scale <= size.width * 0.28, orElse: () => nice.first);
    final w = meters * scale;
    final y = size.height - 12;
    const x = 12.0;
    final back = RRect.fromLTRBR(x - 6, y - 14, x + w + 52, y + 7, const Radius.circular(6));
    canvas.drawRRect(back, Paint()..color = palette.land.withValues(alpha: 0.85));
    final p = Paint()
      ..color = palette.ink
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.square;
    canvas
      ..drawLine(Offset(x, y), Offset(x + w, y), p)
      ..drawLine(Offset(x, y - 5), Offset(x, y), p)
      ..drawLine(Offset(x + w, y - 5), Offset(x + w, y), p);
    final label = TextPainter(
      text: TextSpan(
        text: meters >= 1000 ? '${meters ~/ 1000} km' : '$meters m',
        style: small.copyWith(color: palette.ink, fontSize: 12, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    label.paint(canvas, Offset(x + w + 6, y - label.height / 2 - 1));
  }

  @override
  bool shouldRepaint(_StreetMapPainter old) =>
      old.map != map ||
      old.drawing != drawing ||
      old.center != center ||
      old.scale != scale ||
      old.palette != palette ||
      old.progress != progress ||
      old.compact != compact ||
      old.numbers != numbers;
}
