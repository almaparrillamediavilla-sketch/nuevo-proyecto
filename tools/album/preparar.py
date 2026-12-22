"""Prepara las imágenes hechas en Google Flow para el álbum y las apunta en
album.json.

Uso, desde la raíz del repositorio:

    python3 tools/album/preparar.py CARPETA [--ciudad cordoba]

CARPETA tiene las imágenes tal como salen de Flow (PNG, JPG o WebP), con el
nombre del archivo que dice docs/content/album-prompts-<ciudad>.md: `mm-01.png`,
`sitio-malmuerta.png`, `fondo-mision-malmuerta.png`… Qué es cada una lo dicen
tools/album/ciudades/<ciudad>.json y, para las pegatinas de temática y de
nivel, tools/album/prompts.json, que también dicen a qué parada, pegatina o
página va.

- Cromo: se recorta a 5:7 y queda en 600 × 840 px. El corte se coloca
  donde hay más dibujo: lo que no cabe se pierde, y en la quinta parte de
  abajo va la etiqueta con el nombre. Para elegirlo a mano:
  --encuadre mm-03=0.8 (0 arriba, 1 abajo). Si el dibujo es tan alto que
  cualquier corte se deja algo importante fuera (una columna con su
  estatua), --entero gp-04 lo mete entero encima de la etiqueta y rellena
  lo que falte con el papel vacío de arriba de la misma imagen. Para que
  se haga siempre así, "encuadre": "entero" en su entrada de
  ciudades/<ciudad>.json.
- Pegatina: se le quita el fondo liso (el color de croma que pide su
  prompt) y queda el dibujo recortado por su silueta, con transparencia, a
  512 px por el lado largo. Si Flow le ha pintado un borde blanco, se le
  quita también: la app le pone el suyo, troquelado.
- Fondo de página: se recorta a 9:16 y queda en 720 × 1280 px.

Todo sale en WebP en content/cities/<ciudad>/album/, y album.json se
actualiza: el archivo de cada una, sin tocar su acabado ni lo demás. Las
pegatinas de temática y de nivel, que son las mismas en todas las ciudades,
van siempre al álbum de la ciudad que dice compartidas_en en prompts.json.
Después, desde app/: dart run tool/sync_content.dart

Solo usa Pillow y numpy. No llama a ningún servicio.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[2]
PROMPTS = Path(__file__).with_name("prompts.json")
CITIES = Path(__file__).with_name("ciudades")
SIZES = {"cromo": (600, 840), "fondo": (720, 1280)}
STICKER_SIDE = 512


LABEL = 0.2  # parte de abajo del cromo que tapa la etiqueta con el nombre


def detail_rows(img: Image.Image, width: int = 256) -> np.ndarray:
    """Cuánto dibujo hay en cada fila: bordes marcados (línea, sombras),
    no el grano del papel ni las aguadas suaves."""
    small = img.convert("L").resize((width, max(1, round(img.height * width / img.width))))
    lum = np.asarray(small, dtype=np.float32)
    gx = np.abs(np.diff(lum, axis=1))[:-1, :]
    gy = np.abs(np.diff(lum, axis=0))[:, :-1]
    edges = np.maximum(gx, gy) > 28
    rows = edges.sum(axis=1).astype(np.float32)
    return np.append(rows, rows[-1:])


def best_centering(img: Image.Image, size: tuple[int, int]) -> tuple[float, float]:
    """Dónde cortar una imagen más alta que [size]: el corte que deja más
    dibujo a la vista, con lo que quede bajo la etiqueta valiendo menos y lo
    que se pierda fuera, nada."""
    target = size[0] / size[1]
    if img.width / img.height >= target:
        return (0.5, 0.5)  # más ancha: se recorta por los lados, desde el centro
    rows = detail_rows(img)
    n = len(rows)
    win = min(n, round(n * (img.width / target) / img.height))
    if win >= n:
        return (0.5, 0.5)
    cum = np.concatenate([[0.0], np.cumsum(rows)])
    total = cum[-1]
    label = round(win * LABEL)
    best, best_y = None, (n - win) // 2
    for y in range(n - win + 1):
        shown = cum[y + win - label] - cum[y]
        under = cum[y + win] - cum[y + win - label]
        lost = total - shown - under
        score = shown - 0.6 * under - lost
        if best is None or score > best + 1e-6 or (
            abs(score - best) <= 1e-6 and abs(y - (n - win) / 2) < abs(best_y - (n - win) / 2)
        ):
            best, best_y = score, y
    return (0.5, best_y / (n - win))


def crop_to(img: Image.Image, size: tuple[int, int], centering: tuple[float, float] = (0.5, 0.5)) -> Image.Image:
    """Recorta a la proporción de [size] (por [centering]) y la escala."""
    return ImageOps.fit(img.convert("RGB"), size, Image.Resampling.LANCZOS, centering=centering)


def fit_whole(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """El dibujo entero encima de la etiqueta, sin cortar nada: se amplía
    el papel por donde haga falta y se encuadra lo dibujado con un poco de
    aire. El papel nuevo sale de la franja vacía de arriba de la imagen,
    repetida, y la unión se funde poco a poco."""
    rgb = img.convert("RGB")
    lum = np.asarray(rgb.convert("L"), dtype=np.float32)
    gx = np.abs(np.diff(lum, axis=1))[:-1, :]
    gy = np.abs(np.diff(lum, axis=0))[:, :-1]
    edges = np.maximum(gx, gy) > 28
    rows, cols = edges.sum(axis=1), edges.sum(axis=0)
    # Lo dibujado: filas y columnas con línea de verdad, no motas del papel.
    ys = np.nonzero(rows > rows.max() * 0.02)[0]
    xs = np.nonzero(cols > cols.max() * 0.02)[0]
    top, bottom, left, right = int(ys[0]), int(ys[-1]), int(xs[0]), int(xs[-1])
    target = size[0] / size[1]
    air = 0.04
    h = (bottom - top) / (1 - LABEL - 2 * air)
    w = h * target
    if w < (right - left) * (1 + 2 * air):
        w = (right - left) * (1 + 2 * air)
        h = w / target
    w, h = round(w), round(h)
    y0 = round(top - air * h)
    x0 = round((left + right) / 2 - w / 2)

    arr = np.asarray(rgb, dtype=np.float32)
    # Papel vacío de arriba, sin sus cambios de tono (que al repetirlo se
    # verían como cuadros): solo el color medio y el grano.
    band = rgb.crop((0, 0, rgb.width, max(16, top - 16)))
    smooth = np.asarray(band.filter(ImageFilter.GaussianBlur(24)), dtype=np.float32)
    flat = np.asarray(band, dtype=np.float32) - smooth
    strip = flat + np.median(smooth.reshape(-1, 3), axis=0)
    reps = (h // strip.shape[0] + 2, w // strip.shape[1] + 2)
    tiles = [[strip[:: (-1 if i % 2 else 1), :: (-1 if j % 2 else 1)] for j in range(reps[1])]
             for i in range(reps[0])]
    paper = np.concatenate([np.concatenate(row, axis=1) for row in tiles], axis=0)[:h, :w]

    # La imagen encima, con los bordes fundidos con el papel nuevo.
    fade = max(8, min(rgb.size) // 12)
    ramp_y = np.minimum(np.arange(rgb.height), np.arange(rgb.height)[::-1]) / fade
    ramp_x = np.minimum(np.arange(rgb.width), np.arange(rgb.width)[::-1]) / fade
    alpha = np.clip(np.minimum(ramp_y[:, None], ramp_x[None, :]), 0, 1)[..., None]
    out = paper.copy()
    sy0, sx0 = max(0, y0), max(0, x0)
    sy1, sx1 = min(rgb.height, y0 + h), min(rgb.width, x0 + w)
    dy0, dx0 = sy0 - y0, sx0 - x0
    region = out[dy0:dy0 + sy1 - sy0, dx0:dx0 + sx1 - sx0]
    a = alpha[sy0:sy1, sx0:sx1]
    out[dy0:dy0 + sy1 - sy0, dx0:dx0 + sx1 - sx0] = a * arr[sy0:sy1, sx0:sx1] + (1 - a) * region
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize(size, Image.Resampling.LANCZOS)


def _grow(mask: np.ndarray) -> np.ndarray:
    """La máscara, un píxel más ancha (vecinos en 8 direcciones)."""
    out = mask.copy()
    out[1:, :] |= mask[:-1, :]
    out[:-1, :] |= mask[1:, :]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    out[1:, 1:] |= mask[:-1, :-1]
    out[:-1, :-1] |= mask[1:, 1:]
    out[1:, :-1] |= mask[:-1, 1:]
    out[:-1, 1:] |= mask[1:, :-1]
    return out


def cut_out(img: Image.Image, near: float = 38, far: float = 110) -> Image.Image:
    """Quita el fondo liso de una pegatina.

    El color del fondo es la mediana del borde de la imagen. Es fondo lo que
    se parece a ese color y toca el borde (o se le parece mucho aunque esté
    encerrado, como el hueco de un asa). En el contorno, la transparencia va
    según cuánto se parece, y se le quita el tinte del fondo.
    """
    rgb = np.asarray(img.convert("RGB"), dtype=np.float32)
    h, w, _ = rgb.shape
    edge = max(2, min(h, w) // 100)
    border = np.concatenate(
        [rgb[:edge].reshape(-1, 3), rgb[-edge:].reshape(-1, 3),
         rgb[:, :edge].reshape(-1, 3), rgb[:, -edge:].reshape(-1, 3)]
    )
    bg = np.median(border, axis=0)
    spread = np.percentile(np.linalg.norm(border - bg, axis=1), 90)
    if spread > far * 0.6:
        raise ValueError(
            "el borde no es de un solo color: pide en Flow el fondo liso del prompt"
        )
    dist = np.linalg.norm(rgb - bg, axis=2)
    like = dist < far

    # Fondo que toca el borde: se extiende desde el marco por lo parecido.
    reach = np.zeros_like(like)
    reach[:edge], reach[-edge:], reach[:, :edge], reach[:, -edge:] = True, True, True, True
    reach &= like
    while True:
        grown = _grow(reach) & like
        if grown.sum() == reach.sum():
            break
        reach = grown
    background = reach | (dist < near)
    painted = _drop_painted_border(rgb, background)

    # Transparencia: 0 en el fondo, 1 en el dibujo y gradual en el contorno.
    alpha = np.where(background, 0.0, 1.0)
    rim = _grow(background) & ~background
    soft = np.clip((dist - near) / (far - near), 0.0, 1.0)
    alpha = np.where(rim | (background & ~(dist < near)), soft, alpha)
    alpha = np.where(dist < near, 0.0, alpha)
    if painted.sum() > background.sum():
        # Con borde pintado, todo lo de fuera de la línea va fuera, también
        # la mezcla del fondo con el borde, que dejaría un cerco.
        alpha = np.where(painted, 0.0, alpha)

    # Quitar el tinte del fondo donde es medio transparente.
    a = alpha[..., None]
    unmixed = np.where(a > 0.04, (rgb - (1 - a) * bg) / np.maximum(a, 0.04), rgb)
    out = np.dstack([np.clip(unmixed, 0, 255), alpha * 255]).astype(np.uint8)
    cut = Image.fromarray(out, "RGBA")

    # Fuera las motas sueltas: lo que queda de pie es el dibujo.
    solid = alpha > 0.5
    if solid.sum() < h * w * 0.01:
        raise ValueError("no queda dibujo: el fondo se parece demasiado al motivo")
    box = cut.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    cut = cut.crop(box)
    pad = max(cut.size) // 40
    framed = Image.new("RGBA", (cut.width + 2 * pad, cut.height + 2 * pad))
    framed.paste(cut, (pad, pad))
    framed.thumbnail((STICKER_SIDE, STICKER_SIDE), Image.Resampling.LANCZOS)
    return framed


def _whitish(rgb: np.ndarray) -> np.ndarray:
    """Papel blanco o crema: claro y casi sin color."""
    return (rgb.min(axis=2) > 196) & (rgb.max(axis=2) - rgb.min(axis=2) < 42)


def _drop_painted_border(rgb: np.ndarray, background: np.ndarray, most: int = 120) -> np.ndarray:
    """Si Flow le ha pintado a la pegatina su propio borde blanco alrededor,
    lo suma al fondo, para que solo quede el borde que pone la app.

    Se mira el dibujo por capas de un píxel desde el fondo hacia dentro. Las
    dos o tres primeras son la mezcla del fondo con lo que haya detrás. Si
    después casi todo es blanco, hay borde pintado, y es borde mientras las
    capas sigan siendo blancas. Donde el borde es más ancho, se sigue por el
    blanco hasta la línea del dibujo, como mucho la mitad más.
    """
    white = _whitish(rgb)
    outside = background
    for _ in range(3):  # la mezcla del contorno con el fondo
        grown = _grow(outside)
        ring = grown & ~outside
        if not ring.any():
            return background
        if white[ring].mean() >= 0.9:
            break
        outside = grown
    typical = 0
    while typical < most:
        grown = _grow(outside)
        ring = grown & ~outside
        if not ring.any() or white[ring].mean() < 0.9:
            break
        outside, typical = grown, typical + 1
    if typical < 3:
        return background  # no hay borde pintado
    for _ in range(max(1, typical // 2)):
        grown = outside | (_grow(outside) & white)
        if grown.sum() == outside.sum():
            break
        outside = grown
    # Una capa más, por el halo claro entre el borde y la línea.
    return _grow(outside)


def load_items(city: str) -> dict[str, dict]:
    """Cada archivo, con lo que es y la ciudad en cuyo álbum va."""
    shared = json.loads(PROMPTS.read_text(encoding="utf-8"))
    data = json.loads((CITIES / f"{city}.json").read_text(encoding="utf-8"))
    items: dict[str, dict] = {}
    for kind, key in (("cromo", "cromos"), ("pegatina", "pegatinas"), ("fondo", "fondos")):
        for item in data[key]:
            items[item["file"]] = {**item, "kind": kind, "city": city}
    for item in shared["pegatinas"]:
        items[item["file"]] = {**item, "kind": "pegatina", "city": shared["compartidas_en"]}
    return items


def update_album(album_path: Path, done: list[dict]) -> None:
    album = json.loads(album_path.read_text(encoding="utf-8")) if album_path.exists() else {}
    album.setdefault("made", "Google Flow")
    for key, field, kind in (("cromos", "stop", "cromo"), ("stickers", "id", "pegatina"),
                             ("pages", "route", "fondo")):
        entries = album.setdefault(key, [])
        for item in (d for d in done if d["kind"] == kind):
            target = item["stop"] if kind == "cromo" else item["id"] if kind == "pegatina" else item["route"]
            entry = next((e for e in entries if e.get(field) == target), None)
            if entry is None:
                entry = {field: target}
                entries.append(entry)
            entry["file"] = item["file"] + ".webp"
        entries.sort(key=lambda e: e[field])
    album_path.write_text(json.dumps(album, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("carpeta", type=Path)
    parser.add_argument("--ciudad", default="cordoba")
    parser.add_argument("--encuadre", action="append", default=[], metavar="NOMBRE=0..1",
                        help="dónde cortar un cromo: 0 arriba, 0.5 el centro, 1 abajo")
    parser.add_argument("--entero", action="append", default=[], metavar="NOMBRE",
                        help="un cromo entero, sin cortar: se rellena con papel")
    args = parser.parse_args(argv)
    framing = {}
    for value in args.encuadre:
        name, _, where = value.partition("=")
        framing[name] = (0.5, min(1.0, max(0.0, float(where))))

    items = load_items(args.ciudad)
    done, skipped = [], []
    for path in sorted(args.carpeta.iterdir()):
        if path.suffix.lower() not in {".png", ".jpg", ".jpeg", ".webp"}:
            continue
        item = items.get(path.stem)
        if item is None:
            skipped.append(f"{path.name}: el nombre no está en los prompts de {args.ciudad}")
            continue
        out_dir = ROOT / "content" / "cities" / item["city"] / "album"
        out_dir.mkdir(parents=True, exist_ok=True)
        img = Image.open(path)
        try:
            if item["kind"] == "pegatina":
                result = cut_out(img)
                result.save(out_dir / f"{path.stem}.webp", "WEBP", quality=90, method=6)
            elif path.stem in args.entero or item.get("encuadre") == "entero":
                fit_whole(img, SIZES[item["kind"]]).save(
                    out_dir / f"{path.stem}.webp", "WEBP", quality=84, method=6
                )
            else:
                size = SIZES[item["kind"]]
                centering = framing.get(path.stem) or (
                    best_centering(img, size) if item["kind"] == "cromo" else (0.5, 0.5)
                )
                crop_to(img, size, centering).save(
                    out_dir / f"{path.stem}.webp", "WEBP", quality=84, method=6
                )
        except ValueError as e:
            skipped.append(f"{path.name}: {e}")
            continue
        done.append(item)
        print(f"{path.name} → {item['kind']} {path.stem}.webp")
    for city in sorted({d["city"] for d in done}):
        update_album(ROOT / "content" / "cities" / city / "album" / "album.json",
                     [d for d in done if d["city"] == city])
    for line in skipped:
        print("Sin preparar:", line, file=sys.stderr)
    print(f"{len(done)} preparadas, {len(skipped)} sin preparar.")
    return 1 if skipped else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
