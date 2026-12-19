import 'dart:math' as math;
import 'dart:typed_data';

import 'package:trigger_engine/trigger_engine.dart' show GeoPoint;

/// Tipo de un tramo de calle, como lo escribe `tools/maps/build_city_map.py`.
enum StreetKind {
  /// Avenidas y calles principales.
  major,
  street,

  /// Calles peatonales, senderos y paseos.
  pedestrian,
  steps,

  /// Aceras y pasos de cebra: cuentan para andar, no se dibujan.
  hidden,
}

/// Un punto del plano del mapa, en metros: x hacia el este, y hacia el norte.
typedef MapXY = ({double x, double y});

/// Recuadro en metros del plano del mapa.
class MapBox {
  const MapBox(this.left, this.bottom, this.right, this.top);

  final double left, bottom, right, top;

  double get width => right - left;
  double get height => top - bottom;
  MapXY get center => (x: (left + right) / 2, y: (bottom + top) / 2);

  bool contains(MapXY p, [double margin = 0]) =>
      p.x >= left - margin &&
      p.x <= right + margin &&
      p.y >= bottom - margin &&
      p.y <= top + margin;

  /// El recuadro que cubre [points], con al menos [minSide] metros por lado.
  static MapBox around(Iterable<MapXY> points, {double minSide = 0}) {
    var l = double.infinity, b = double.infinity;
    var r = -double.infinity, t = -double.infinity;
    for (final p in points) {
      l = math.min(l, p.x);
      r = math.max(r, p.x);
      b = math.min(b, p.y);
      t = math.max(t, p.y);
    }
    if (r - l < minSide) (l, r) = ((l + r - minSide) / 2, (l + r + minSide) / 2);
    if (t - b < minSide) (b, t) = ((b + t - minSide) / 2, (b + t + minSide) / 2);
    return MapBox(l, b, r, t);
  }
}

/// Un tramo de calle entre dos cruces, con todos sus puntos [x0, y0, x1, ...].
class StreetEdge {
  StreetEdge(this.a, this.b, this.kind, this.points) : length = _length(points);

  final int a, b;
  final StreetKind kind;
  final Float64List points;

  /// Metros de punta a punta.
  final double length;

  int get pointCount => points.length ~/ 2;

  static double _length(Float64List p) {
    var m = 0.0;
    for (var i = 2; i < p.length; i += 2) {
      m += _dist(p[i - 2], p[i - 1], p[i], p[i + 1]);
    }
    return m;
  }
}

/// Dónde cae un punto en la red de calles: el tramo, los metros desde su
/// cruce `a` y a cuántos metros de la calle estaba.
class StreetSnap {
  const StreetSnap(this.edge, this.along, this.offset);

  final int edge;
  final double along;
  final double offset;
}

/// El camino a pie entre dos puntos por las calles.
class StreetPath {
  const StreetPath(this.meters, this.points);

  final double meters;

  /// Puntos del camino en el plano del mapa, del primero al último.
  final List<MapXY> points;
}

/// Mapa de calles de una ciudad: lo que se dibuja (agua, parques, plazas,
/// edificios y calles) y la red por la que se anda. Sale de
/// `content/cities/<ciudad>/map.json`, con datos de OpenStreetMap a través
/// de Overture Maps; se lee del móvil, sin conexión.
///
/// El camino a pie sigue la misma regla que el script que escribe el mapa:
/// cada punto se lleva al tramo de calle más cercano y se busca el camino
/// más corto. Así los metros entre paradas que trae el archivo ([stopMeters])
/// son los mismos que da [route] en el móvil.
class CityMap {
  CityMap._({
    required this.origin,
    required this.attribution,
    required this.areas,
    required this.water,
    required this.green,
    required this.plazas,
    required this.buildings,
    required this.lines,
    required this.nodes,
    required this.edges,
    required this._stopIndex,
    required this._stopMeters,
  }) : _kx = 111320 * math.cos(origin.latitude * math.pi / 180),
       _ky = 110574 {
    _adjacency = List.generate(nodes.length ~/ 2, (_) => <int>[]);
    for (final (i, e) in edges.indexed) {
      _adjacency[e.a].add(i);
      _adjacency[e.b].add(i);
    }
  }

  /// Lee `map.json` (coordenadas en decímetros, cada punto relativo al
  /// anterior).
  factory CityMap.parse(Map<String, Object?> json) {
    final origin = (json['origin'] as List).cast<num>();
    final scale = json['unit'] == 'dm' ? 0.1 : 1.0;
    Float64List ring(List<Object?> flat, {double x0 = 0, double y0 = 0, bool relative = false}) {
      final out = Float64List(flat.length);
      var x = x0, y = y0;
      for (var i = 0; i < flat.length; i += 2) {
        final dx = (flat[i] as num) * scale, dy = (flat[i + 1] as num) * scale;
        if (i == 0 && !relative) {
          x = dx;
          y = dy;
        } else {
          x += dx;
          y += dy;
        }
        out[i] = x;
        out[i + 1] = y;
      }
      return out;
    }

    List<List<Float64List>> polygons(String key) => [
      for (final p in (json[key] as List? ?? const []))
        [for (final r in p as List) ring(r as List)],
    ];

    final rawNodes = (json['nodes'] as List).cast<num>();
    final nodes = Float64List(rawNodes.length);
    for (var i = 0; i < rawNodes.length; i++) {
      nodes[i] = rawNodes[i] * scale;
    }
    final edges = <StreetEdge>[];
    for (final raw in json['edges'] as List) {
      final e = raw as List;
      final a = e[0] as int, b = e[1] as int;
      final mid = ring(e.sublist(3), x0: nodes[2 * a], y0: nodes[2 * a + 1], relative: true);
      final pts = Float64List(mid.length + 4)
        ..[0] = nodes[2 * a]
        ..[1] = nodes[2 * a + 1]
        ..setRange(2, 2 + mid.length, mid)
        ..[mid.length + 2] = nodes[2 * b]
        ..[mid.length + 3] = nodes[2 * b + 1];
      edges.add(StreetEdge(a, b, StreetKind.values[e[2] as int], pts));
    }
    final order = (json['stopOrder'] as List? ?? const []).cast<String>();
    final stopsJson = json['stops'] as Map<String, Object?>? ?? const {};
    return CityMap._(
      origin: GeoPoint(origin[0].toDouble(), origin[1].toDouble()),
      attribution: json['attribution'] as String? ?? '© OpenStreetMap',
      areas: [
        for (final a in json['areas'] as List)
          () {
            final v = (a as List).cast<num>();
            return MapBox(v[0] * scale, v[1] * scale, v[2] * scale, v[3] * scale);
          }(),
      ],
      water: polygons('water'),
      green: polygons('green'),
      plazas: polygons('plazas'),
      buildings: [for (final p in polygons('buildings')) p.first],
      lines: [
        for (final l in (json['lines'] as List? ?? const []))
          (kind: StreetKind.values[(l as List).first as int], points: ring(l.sublist(1))),
      ],
      nodes: nodes,
      edges: edges,
      stopIndex: {for (final (i, id) in order.indexed) id: i},
      stopMeters: [for (final id in order) Int32List.fromList((stopsJson[id] as List).cast<int>())],
    );
  }

  /// Latitud y longitud del punto (0, 0) del plano.
  final GeoPoint origin;

  /// Crédito de los datos, que pide su licencia.
  final String attribution;

  /// Las zonas que cubre el mapa.
  final List<MapBox> areas;

  /// Polígonos: cada uno, su borde y sus huecos, como [x0, y0, x1, ...].
  final List<List<Float64List>> water, green, plazas;

  /// Contorno de cada edificio.
  final List<Float64List> buildings;

  /// Calles que se dibujan pero no cuentan para andar.
  final List<({StreetKind kind, Float64List points})> lines;

  /// [x, y, ...] de cada cruce.
  final Float64List nodes;
  final List<StreetEdge> edges;

  final Map<String, int> _stopIndex;
  final List<Int32List> _stopMeters;
  final double _kx, _ky;
  late final List<List<int>> _adjacency;

  MapXY project(GeoPoint p) =>
      (x: (p.longitude - origin.longitude) * _kx, y: (p.latitude - origin.latitude) * _ky);

  /// Está dentro de alguna zona del mapa (con [margin] metros de holgura).
  bool covers(GeoPoint p, {double margin = 0}) {
    final xy = project(p);
    return areas.any((a) => a.contains(xy, margin));
  }

  /// Metros a pie por las calles entre dos paradas, calculados al preparar
  /// el mapa. `null` si alguna no está en el mapa o no hay camino.
  double? stopMeters(String from, String to) {
    final i = _stopIndex[from], j = _stopIndex[to];
    if (i == null || j == null) return null;
    final m = _stopMeters[i][j];
    return m < 0 ? null : m.toDouble();
  }

  bool hasStop(String id) => _stopIndex.containsKey(id);

  /// El tramo de calle más cercano a [p].
  StreetSnap snap(MapXY p) {
    var best = double.infinity;
    var edge = -1;
    var along = 0.0;
    for (var e = 0; e < edges.length; e++) {
      final pts = edges[e].points;
      var walked = 0.0;
      for (var i = 0; i + 3 < pts.length; i += 2) {
        final x1 = pts[i], y1 = pts[i + 1], x2 = pts[i + 2], y2 = pts[i + 3];
        final dx = x2 - x1, dy = y2 - y1;
        final seg = math.sqrt(dx * dx + dy * dy);
        final t = seg == 0
            ? 0.0
            : (((p.x - x1) * dx + (p.y - y1) * dy) / (seg * seg)).clamp(0.0, 1.0);
        final qx = x1 + t * dx, qy = y1 + t * dy;
        final d2 = (p.x - qx) * (p.x - qx) + (p.y - qy) * (p.y - qy);
        if (d2 < best) {
          best = d2;
          edge = e;
          along = walked + t * seg;
        }
        walked += seg;
      }
    }
    return StreetSnap(edge, along, math.sqrt(best));
  }

  // GeoPoint no compara por valor: las claves son (latitud, longitud).
  final _snaps = <(double, double), StreetSnap>{};
  StreetSnap _snapOf(GeoPoint p) =>
      _snaps.putIfAbsent((p.latitude, p.longitude), () => snap(project(p)));

  ({(double, double) at, Float64List dist, Int32List via})? _lastSearch;

  /// Distancias a pie desde [from] hasta cada cruce (Dijkstra). Se guarda la
  /// última, porque el creador de rutas pregunta muchas veces desde la salida.
  ({Float64List dist, Int32List via}) _search(GeoPoint from) {
    final last = _lastSearch;
    if (last != null && last.at == (from.latitude, from.longitude)) {
      return (dist: last.dist, via: last.via);
    }
    final s = _snapOf(from);
    final n = nodes.length ~/ 2;
    final dist = Float64List(n)..fillRange(0, n, double.infinity);
    // Por qué tramo se llegó a cada cruce; -1 si es uno de los de salida.
    final via = Int32List(n)..fillRange(0, n, -2);
    final heap = _Heap();
    final e = edges[s.edge];
    void seed(int node, double d) {
      if (d < dist[node]) {
        dist[node] = d;
        via[node] = -1;
        heap.push(d, node);
      }
    }

    seed(e.a, s.along);
    seed(e.b, e.length - s.along);
    final done = Uint8List(n);
    while (heap.isNotEmpty) {
      final (d, node) = heap.pop();
      if (done[node] == 1) continue;
      done[node] = 1;
      for (final i in _adjacency[node]) {
        final edge = edges[i];
        final other = edge.a == node ? edge.b : edge.a;
        final nd = d + edge.length;
        if (nd < dist[other]) {
          dist[other] = nd;
          via[other] = i;
          heap.push(nd, other);
        }
      }
    }
    _lastSearch = (at: (from.latitude, from.longitude), dist: dist, via: via);
    return (dist: dist, via: via);
  }

  /// Metros a pie por las calles de [from] a [to], o `null` si no hay camino.
  double? meters(GeoPoint from, GeoPoint to) => _best(from, to)?.meters;

  ({double meters, int end, bool same})? _best(GeoPoint from, GeoPoint to) {
    final search = _search(from);
    final s = _snapOf(from), t = _snapOf(to);
    final e = edges[t.edge];
    ({double meters, int end, bool same})? best;
    void offer(double m, int end, bool same) {
      if (m.isFinite && (best == null || m < best!.meters)) {
        best = (meters: m, end: end, same: same);
      }
    }

    offer(search.dist[e.a] + t.along, e.a, false);
    offer(search.dist[e.b] + e.length - t.along, e.b, false);
    if (s.edge == t.edge) offer((s.along - t.along).abs(), -1, true);
    return best;
  }

  /// El camino a pie por las calles de [from] a [to], desde el punto de la
  /// calle más cercano a cada uno. `null` si no hay camino.
  StreetPath? route(GeoPoint from, GeoPoint to) {
    final best = _best(from, to);
    if (best == null) return null;
    final s = _snapOf(from), t = _snapOf(to);
    final points = <MapXY>[];
    void add(Iterable<MapXY> ps) {
      for (final p in ps) {
        if (points.isEmpty || points.last != p) points.add(p);
      }
    }

    if (best.same) {
      add(_cut(edges[s.edge], s.along, t.along));
      return StreetPath(best.meters, points);
    }
    final search = _search(from);
    // De atrás adelante: del cruce final al de salida.
    final chain = <int>[];
    var node = best.end;
    while (search.via[node] >= 0) {
      final i = search.via[node];
      chain.add(i);
      final e = edges[i];
      node = e.a == node ? e.b : e.a;
    }
    final first = edges[s.edge];
    add(_cut(first, s.along, node == first.a ? 0 : first.length));
    var at = node;
    for (final i in chain.reversed) {
      final e = edges[i];
      add(_cut(e, e.a == at ? 0 : e.length, e.a == at ? e.length : 0));
      at = e.a == at ? e.b : e.a;
    }
    final last = edges[t.edge];
    add(_cut(last, at == last.a ? 0 : last.length, t.along));
    return StreetPath(best.meters, points);
  }

  /// El trozo de un tramo entre dos distancias desde su cruce `a`, en el
  /// sentido de [from] a [to].
  static List<MapXY> _cut(StreetEdge e, double from, double to) {
    final lo = math.min(from, to), hi = math.max(from, to);
    final p = e.points;
    final out = <MapXY>[];
    var walked = 0.0;
    for (var i = 0; i + 3 < p.length; i += 2) {
      final seg = _dist(p[i], p[i + 1], p[i + 2], p[i + 3]);
      final s0 = walked, s1 = walked + seg;
      if (s1 >= lo && s0 <= hi) {
        MapXY at(double s) {
          final t = seg == 0 ? 0.0 : (s - s0) / seg;
          return (x: p[i] + t * (p[i + 2] - p[i]), y: p[i + 1] + t * (p[i + 3] - p[i + 1]));
        }

        if (out.isEmpty) out.add(at(math.max(lo, s0)));
        out.add(at(math.min(hi, s1)));
      }
      walked = s1;
    }
    return from <= to ? out : out.reversed.toList();
  }
}

double _dist(double x1, double y1, double x2, double y2) {
  final dx = x2 - x1, dy = y2 - y1;
  return math.sqrt(dx * dx + dy * dy);
}

/// Montículo mínimo de (distancia, cruce).
class _Heap {
  final _d = <double>[];
  final _n = <int>[];

  bool get isNotEmpty => _d.isNotEmpty;

  void push(double d, int n) {
    _d.add(d);
    _n.add(n);
    var i = _d.length - 1;
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (_d[parent] <= _d[i]) break;
      _swap(i, parent);
      i = parent;
    }
  }

  (double, int) pop() {
    final top = (_d.first, _n.first);
    final lastD = _d.removeLast(), lastN = _n.removeLast();
    if (_d.isNotEmpty) {
      _d[0] = lastD;
      _n[0] = lastN;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _d.length && _d[l] < _d[m]) m = l;
        if (r < _d.length && _d[r] < _d[m]) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  void _swap(int i, int j) {
    final d = _d[i];
    _d[i] = _d[j];
    _d[j] = d;
    final n = _n[i];
    _n[i] = _n[j];
    _n[j] = n;
  }
}
