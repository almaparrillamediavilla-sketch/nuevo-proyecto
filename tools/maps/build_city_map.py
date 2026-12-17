"""Prepara el mapa de calles de una ciudad para la app, con datos abiertos.

Uso:
    python3 -m venv /tmp/mapas && /tmp/mapas/bin/pip install -r tools/maps/requirements.txt
    /tmp/mapas/bin/python tools/maps/build_city_map.py cordoba [--release 2026-12-16.0]

Lee los puntos de las paradas de `content/cities/<ciudad>/places.json`,
agrupa las paradas cercanas en zonas y, para cada zona (con 500 m de margen),
descarga de Overture Maps las calles, el agua, los parques, las plazas y los
edificios. Overture es gratuito: se lee del almacén público de Amazon S3 sin
cuenta ni clave. Sus calles, agua y usos del suelo vienen de OpenStreetMap
(ODbL); parte de los edificios, del Instituto Geográfico Nacional (CC BY 4.0).

Escribe `content/cities/<ciudad>/map.json`:

- `origin`: latitud y longitud del punto (0, 0). Las coordenadas son enteros
  en decímetros: x hacia el este e y hacia el norte.
- `areas`: los recuadros que cubre el mapa.
- `water`, `green`, `plazas`, `buildings`: polígonos; cada uno, una lista de
  anillos (el primero, el borde; los demás, huecos) y cada anillo,
  [x0, y0, dx1, dy1, ...], con cada punto relativo al anterior.
- `nodes`: [x, y, ...] de los cruces de la red por la que se puede andar.
- `edges`: [a, b, tipo, dx1, dy1, ...]: un tramo de calle del cruce a al b;
  los puntos intermedios, relativos al anterior empezando en a. Tipo: 0 vía
  principal, 1 calle, 2 calle peatonal o sendero, 3 escaleras, 4 acera o
  paso de cebra (cuenta para andar, no se dibuja).
- `lines`: [tipo, x0, y0, dx1, dy1, ...]: calles que se dibujan pero no
  cuentan para andar (autovías, trozos sueltos).
- `stops`: id de parada → metros a pie por la calle hasta cada otra parada,
  en el orden de `stopOrder`; -1 si no hay camino.

La app calcula en el móvil, con `nodes` y `edges`, el camino a pie por las
calles; `stops` adelanta esas cuentas para el creador de rutas. Las dos
siguen la misma regla: cada punto se lleva al tramo de calle más cercano y
se busca el camino más corto. Una prueba de la app comprueba que coinciden.
"""
from __future__ import annotations

import argparse
import datetime
import heapq
import json
import math
import pathlib
import sys

import pyarrow.compute as pc
import pyarrow.dataset as ds
import pyarrow.fs as fs
import pyarrow.parquet as pq
from shapely import wkb
from shapely.geometry import LineString, MultiPolygon, Polygon, box

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = ROOT / 'tools' / 'maps' / '.cache'
THEMES = {'segment': 'transportation', 'water': 'base', 'land_use': 'base', 'building': 'buildings'}
MARGIN_M = 500
CLUSTER_M = 2000
UNIT = 10  # decímetros por metro

MAJOR = {'primary', 'secondary', 'tertiary'}
STREET = {'residential', 'living_street', 'unclassified', 'service', 'unknown'}
FOOT = {'pedestrian', 'footway', 'path', 'cycleway', 'track', 'bridleway'}
HIDDEN_SUBCLASS = {'sidewalk', 'crosswalk', 'cycle_crossing', 'driveway', 'parking_aisle'}
NO_WALK = {'motorway', 'trunk'}
WATER = {'river', 'water', 'canal', 'pond', 'lake', 'reservoir'}
GREEN = {
    ('horticulture', 'garden'), ('horticulture', 'flowerbed'), ('park', 'park'),
    ('managed', 'grass'), ('recreation', 'pitch'), ('recreation', 'playground'),
    ('recreation', 'recreation_ground'), ('protected', 'nature_reserve'),
    ('cemetery', 'cemetery'), ('park', 'garden'),
}
PLAZA = {('pedestrian', 'plaza'), ('pedestrian', 'pedestrian')}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('city')
    ap.add_argument('--release', default='2026-12-16.0')
    args = ap.parse_args()
    city_dir = ROOT / 'content' / 'cities' / args.city
    places = json.loads((city_dir / 'places.json').read_text())['stops']
    stops = {k: (v['lat'], v['lon']) for k, v in sorted(places.items())}

    clusters = _clusters(list(stops.values()))
    lat0 = (min(p[0] for p in stops.values()) + max(p[0] for p in stops.values())) / 2
    lon0 = (min(p[1] for p in stops.values()) + max(p[1] for p in stops.values())) / 2
    proj = Projection(lat0, lon0)

    out = {
        'about': 'Mapa de calles para dibujar las rutas y calcular el camino a pie. '
                 'Lo escribe tools/maps/build_city_map.py; no se edita a mano.',
        'attribution': '© colaboradores de OpenStreetMap (ODbL) · Overture Maps · '
                       'Edificios: OpenStreetMap e IGN España (CC BY 4.0)',
        'source': f'Overture Maps, versión {args.release}',
        'consulted': datetime.date.today().isoformat(),
        'origin': [round(lat0, 7), round(lon0, 7)],
        'unit': 'dm',
        'areas': [], 'water': [], 'green': [], 'plazas': [], 'buildings': [],
        'nodes': [], 'edges': [], 'lines': [],
    }
    graph = Graph()
    for pts in clusters:
        south, north = min(p[0] for p in pts), max(p[0] for p in pts)
        west, east = min(p[1] for p in pts), max(p[1] for p in pts)
        dlat = MARGIN_M / 111_320
        dlon = MARGIN_M / (111_320 * math.cos(math.radians(lat0)))
        bbox = (round(west - dlon, 4), round(south - dlat, 4), round(east + dlon, 4), round(north + dlat, 4))
        clip = box(*proj.xy(bbox[1], bbox[0]), *proj.xy(bbox[3], bbox[2]))
        out['areas'].append([round(v) for v in clip.bounds])
        print(f'zona {bbox}: {len(pts)} paradas', file=sys.stderr)
        _polygons(out, proj, clip, args.release, bbox)
        _streets(graph, out, proj, clip, args.release, bbox)

    graph.keep_main_components(len(out['areas']), out)
    out['nodes'], out['edges'] = graph.export()
    order = list(stops)
    snaps = {k: graph.snap(proj.xy(*p)) for k, p in stops.items()}
    out['stopOrder'] = order
    out['stops'] = {}
    for k in order:
        dist = graph.distances_from(snaps[k])
        out['stops'][k] = [
            -1 if (m := graph.distance_to(dist, snaps[k], snaps[j])) is None else round(m)
            for j in order
        ]
    far = [(k, round(s.offset)) for k, s in snaps.items() if s.offset > 120]
    if far:
        print('paradas a más de 120 m de una calle:', far, file=sys.stderr)
    path = city_dir / 'map.json'
    text = json.dumps(out, ensure_ascii=False, separators=(',', ':'))
    path.write_text(text + '\n')
    print(f'{path.relative_to(ROOT)}: {len(text) // 1024} KB, {len(out["nodes"]) // 2} cruces, '
          f'{len(out["edges"])} tramos, {len(out["buildings"])} edificios', file=sys.stderr)


class Projection:
    """Plano local en decímetros: x al este, y al norte."""

    def __init__(self, lat0: float, lon0: float):
        self.lat0, self.lon0 = lat0, lon0
        self.kx = 111_320 * math.cos(math.radians(lat0)) * UNIT
        self.ky = 110_574 * UNIT

    def xy(self, lat: float, lon: float) -> tuple[float, float]:
        return ((lon - self.lon0) * self.kx, (lat - self.lat0) * self.ky)

    def geom(self, g):
        import shapely
        return shapely.transform(g, lambda c: (c - [self.lon0, self.lat0]) * [self.kx, self.ky])


def _clusters(points: list[tuple[float, float]]) -> list[list[tuple[float, float]]]:
    groups: list[list[tuple[float, float]]] = []
    for p in points:
        near = [g for g in groups if any(_meters(p, q) < CLUSTER_M for q in g)]
        merged = [p] + [q for g in near for q in g]
        groups = [g for g in groups if g not in near] + [merged]
    return groups


def _meters(a, b) -> float:
    dlat = (a[0] - b[0]) * 110_574
    dlon = (a[1] - b[1]) * 111_320 * math.cos(math.radians(a[0]))
    return math.hypot(dlat, dlon)


def _fetch(release: str, typ: str, bbox: tuple) -> list[dict]:
    CACHE.mkdir(parents=True, exist_ok=True)
    cached = CACHE / f'{release}-{typ}-{"_".join(map(str, bbox))}.parquet'
    if not cached.exists():
        s3 = fs.S3FileSystem(anonymous=True, region='us-west-2')
        d = ds.dataset(f'overturemaps-us-west-2/release/{release}/theme={THEMES[typ]}/type={typ}/',
                       filesystem=s3, format='parquet')
        xmin, ymin, xmax, ymax = bbox
        f = ((pc.field('bbox', 'xmin') < xmax) & (pc.field('bbox', 'xmax') > xmin)
             & (pc.field('bbox', 'ymin') < ymax) & (pc.field('bbox', 'ymax') > ymin))
        pq.write_table(d.to_table(filter=f), cached)
    return pq.read_table(cached).to_pylist()


def _ring(coords) -> list[int]:
    pts = [(round(x), round(y)) for x, y in coords]
    if len(pts) > 1 and pts[0] == pts[-1]:
        pts = pts[:-1]
    flat, prev = [], (0, 0)
    for i, p in enumerate(pts):
        if i and p == prev:
            continue
        flat += [p[0] - prev[0], p[1] - prev[1]] if i else [p[0], p[1]]
        prev = p
    return flat


def _polys(g) -> list[Polygon]:
    if isinstance(g, Polygon):
        return [g]
    if isinstance(g, MultiPolygon):
        return list(g.geoms)
    if hasattr(g, 'geoms'):
        return [p for part in g.geoms for p in _polys(part)]
    return []


def _add_polygons(target: list, geom, clip, simplify: float, min_area: float, holes: bool = True):
    geom = geom.intersection(clip)
    for p in _polys(geom):
        p = p.simplify(simplify, preserve_topology=True)
        if p.is_empty or p.area < min_area:
            continue
        rings = [_ring(p.exterior.coords)]
        if holes:
            rings += [_ring(r.coords) for r in p.interiors if Polygon(r).area >= min_area]
        if len(rings[0]) >= 6:
            target.append(rings)


def _polygons(out, proj, clip, release, bbox):
    for r in _fetch(release, 'water', bbox):
        if r['subtype'] in WATER or r['class'] in WATER:
            g = proj.geom(wkb.loads(r['geometry']))
            if g.geom_type in ('Polygon', 'MultiPolygon'):
                _add_polygons(out['water'], g, clip, 5, 40 * UNIT * UNIT)
    for r in _fetch(release, 'land_use', bbox):
        key = (r['subtype'], r['class'])
        target = out['green'] if key in GREEN else out['plazas'] if key in PLAZA else None
        if target is not None:
            g = proj.geom(wkb.loads(r['geometry']))
            _add_polygons(target, g, clip, 5, 20 * UNIT * UNIT)
    for r in _fetch(release, 'building', bbox):
        if r.get('is_underground'):
            continue
        g = proj.geom(wkb.loads(r['geometry']))
        _add_polygons(out['buildings'], g, clip, 5, 6 * UNIT * UNIT, holes=False)


def _walkable(r: dict) -> bool:
    if r['subtype'] != 'road' or r['class'] in NO_WALK:
        return False
    general = foot = None
    for a in r['access_restrictions'] or []:
        when = a.get('when') or {}
        if any(when.get(k) for k in ('heading', 'during', 'vehicle', 'using', 'recognized')):
            continue
        mode = when.get('mode')
        if mode is None:
            general = a['access_type']
        elif 'foot' in mode:
            foot = a['access_type']
    return (foot or general) != 'denied'


def _kind(r: dict) -> int:
    if r['subclass'] in HIDDEN_SUBCLASS:
        return 4
    c = r['class']
    if c == 'steps':
        return 3
    if c in MAJOR:
        return 0
    if c in FOOT:
        return 2
    return 1


def _streets(graph: 'Graph', out, proj, clip, release, bbox):
    for r in _fetch(release, 'segment', bbox):
        if r['subtype'] != 'road':
            continue
        line = proj.geom(wkb.loads(r['geometry']))
        if not _walkable(r):
            if r['class'] in NO_WALK:
                for part in _lines(line.intersection(clip)):
                    out['lines'].append([0] + _ring(part.simplify(5).coords))
            continue
        kind = _kind(r)
        cons = sorted((c['at'], c['connector_id']) for c in r['connectors'] or [])
        if not cons:
            continue
        # Se parte el segmento en cada cruce; cada trozo es un tramo del grafo.
        total = line.length
        for (a_at, a_id), (b_at, b_id) in zip(cons, cons[1:]):
            piece = _substring(line, a_at * total, b_at * total)
            if piece is None:
                continue
            graph.add(a_id, b_id, kind, piece, clip)


def _lines(g):
    if isinstance(g, LineString):
        return [g] if not g.is_empty and len(g.coords) > 1 else []
    return [p for part in getattr(g, 'geoms', []) for p in _lines(part)]


def _substring(line: LineString, start: float, end: float):
    from shapely.ops import substring
    piece = substring(line, start, end)
    if piece.is_empty or piece.geom_type != 'LineString' or len(piece.coords) < 2:
        return None
    return piece


class Snap:
    """Dónde cae un punto en la red: tramo, punto del tramo y metros recorridos
    desde su cruce a."""

    def __init__(self, edge: int, along: float, length: float, offset: float):
        self.edge, self.along, self.length, self.offset = edge, along, length, offset


class Graph:
    def __init__(self):
        self.ids: dict[str, int] = {}
        self.xy: list[tuple[int, int]] = []
        self.edges: list[tuple[int, int, int, list[tuple[int, int]]]] = []

    def node(self, cid: str, p) -> int:
        if cid not in self.ids:
            self.ids[cid] = len(self.xy)
            self.xy.append((round(p[0]), round(p[1])))
        return self.ids[cid]

    def add(self, a_id, b_id, kind, piece: LineString, clip):
        if not piece.intersects(clip):
            return
        piece = piece.simplify(5)
        coords = list(piece.coords)
        a = self.node(a_id, coords[0])
        b = self.node(b_id, coords[-1])
        if a == b and len(coords) < 3:
            return
        mid = [(round(x), round(y)) for x, y in coords[1:-1]]
        self.edges.append((a, b, kind, mid))

    def points(self, e) -> list[tuple[int, int]]:
        a, b, _, mid = self.edges[e]
        return [self.xy[a], *mid, self.xy[b]]

    def length(self, e) -> float:
        p = self.points(e)
        return sum(math.dist(p[i], p[i + 1]) for i in range(len(p) - 1)) / UNIT

    def keep_main_components(self, n_areas: int, out):
        """Deja en la red la parte conectada más grande de cada zona; los
        trozos sueltos se dibujan, pero no se usan para andar."""
        parent = list(range(len(self.xy)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i

        for a, b, _, _ in self.edges:
            parent[find(a)] = find(b)
        size: dict[int, float] = {}
        for e, (a, _, _, _) in enumerate(self.edges):
            size[find(a)] = size.get(find(a), 0) + self.length(e)
        main = set()
        for area in out['areas']:
            zone = box(*area)
            inside = {find(a) for e, (a, _, _, _) in enumerate(self.edges)
                      if zone.contains(_point(self.xy[a]))}
            if inside:
                main.add(max(inside, key=lambda c: size[c]))
        keep, drop = [], []
        for e, edge in enumerate(self.edges):
            (keep if find(edge[0]) in main else drop).append(e)
        for e in drop:
            if self.edges[e][2] != 4:
                out['lines'].append([self.edges[e][2]] + _ring(self.points(e)))
        used = sorted({n for e in keep for n in self.edges[e][:2]})
        remap = {n: i for i, n in enumerate(used)}
        self.xy = [self.xy[n] for n in used]
        self.edges = [(remap[a], remap[b], k, mid) for a, b, k, mid in (self.edges[e] for e in keep)]

    def export(self):
        nodes = [v for p in self.xy for v in p]
        edges = []
        for a, b, kind, mid in self.edges:
            flat, prev = [], self.xy[a]
            for p in mid:
                flat += [p[0] - prev[0], p[1] - prev[1]]
                prev = p
            edges.append([a, b, kind] + flat)
        return nodes, edges

    def snap(self, p) -> Snap:
        """El punto de la red más cercano (mismo cálculo que la app)."""
        best = None
        for e in range(len(self.edges)):
            pts = self.points(e)
            walked = 0.0
            for i in range(len(pts) - 1):
                (x1, y1), (x2, y2) = pts[i], pts[i + 1]
                dx, dy = x2 - x1, y2 - y1
                seg = math.hypot(dx, dy)
                t = 0.0 if seg == 0 else max(0.0, min(1.0, ((p[0] - x1) * dx + (p[1] - y1) * dy) / (seg * seg)))
                qx, qy = x1 + t * dx, y1 + t * dy
                d2 = (p[0] - qx) ** 2 + (p[1] - qy) ** 2
                if best is None or d2 < best[0]:
                    best = (d2, e, (walked + t * seg) / UNIT)
                walked += seg
        d2, e, along = best
        return Snap(e, along, self.length(e), math.sqrt(d2) / UNIT)

    def adjacency(self):
        if not hasattr(self, '_adj'):
            self._adj = [[] for _ in self.xy]
            for e, (a, b, _, _) in enumerate(self.edges):
                w = self.length(e)
                self._adj[a].append((b, w))
                self._adj[b].append((a, w))
        return self._adj

    def distances_from(self, s: Snap) -> dict[int, float]:
        a, b, _, _ = self.edges[s.edge]
        start = {a: s.along, b: s.length - s.along}
        dist: dict[int, float] = {}
        heap = [(d, n) for n, d in start.items()]
        heapq.heapify(heap)
        adj = self.adjacency()
        while heap:
            d, n = heapq.heappop(heap)
            if n in dist:
                continue
            dist[n] = d
            for m, w in adj[n]:
                if m not in dist:
                    heapq.heappush(heap, (d + w, m))
        return dist

    def distance_to(self, dist, s: Snap, t: Snap):
        a, b, _, _ = self.edges[t.edge]
        options = []
        if a in dist:
            options.append(dist[a] + t.along)
        if b in dist:
            options.append(dist[b] + t.length - t.along)
        if s.edge == t.edge:
            options.append(abs(s.along - t.along))
        return min(options) if options else None


def _point(p):
    from shapely.geometry import Point
    return Point(p)


if __name__ == '__main__':
    main()
