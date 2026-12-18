"""Prepara las imágenes hechas en Google Flow para el álbum y las apunta en
album.json.

Uso, desde la raíz del repositorio:

    python3 tools/album/preparar.py CARPETA [--ciudad cordoba]

CARPETA tiene las imágenes tal como salen de Flow (PNG, JPG o WebP), con el
nombre del archivo que dice docs/content/album-prompts.md: `mm-01.png`,
`sitio-malmuerta.png`, `fondo-mision-malmuerta.png`… Qué es cada una lo dice
tools/album/prompts.json, que también dice a qué parada, pegatina o página va.

- Cromo: se recorta a 5:7 desde el centro y queda en 600 × 840 px.
- Pegatina: se le quita el fondo liso (el color de croma que pide su
  prompt) y queda el dibujo recortado por su silueta, con transparencia, a
  512 px por el lado largo. La app le pone el borde blanco troquelado.
- Fondo de página: se recorta a 9:16 y queda en 720 × 1280 px.

Todo sale en WebP en content/cities/<ciudad>/album/, y album.json se
actualiza: el archivo de cada una, sin tocar su acabado ni lo demás.
Después, desde app/: dart run tool/sync_content.dart

Solo usa Pillow y numpy. No llama a ningún servicio.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
PROMPTS = Path(__file__).with_name("prompts.json")
SIZES = {"cromo": (600, 840), "fondo": (720, 1280)}
STICKER_SIDE = 512


def crop_to(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Recorta desde el centro a la proporción de [size] y la escala."""
    return ImageOps.fit(img.convert("RGB"), size, Image.Resampling.LANCZOS, centering=(0.5, 0.5))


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

    # Transparencia: 0 en el fondo, 1 en el dibujo y gradual en el contorno.
    alpha = np.where(background, 0.0, 1.0)
    rim = _grow(background) & ~background
    soft = np.clip((dist - near) / (far - near), 0.0, 1.0)
    alpha = np.where(rim | (background & ~(dist < near)), soft, alpha)
    alpha = np.where(dist < near, 0.0, alpha)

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


def load_items() -> dict[str, dict]:
    data = json.loads(PROMPTS.read_text(encoding="utf-8"))
    items: dict[str, dict] = {}
    for kind, key in (("cromo", "cromos"), ("pegatina", "pegatinas"), ("fondo", "fondos")):
        for item in data[key]:
            items[item["file"]] = {**item, "kind": kind}
    return items


def update_album(album_path: Path, done: list[dict]) -> None:
    album = json.loads(album_path.read_text(encoding="utf-8"))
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
    args = parser.parse_args(argv)

    items = load_items()
    out_dir = ROOT / "content" / "cities" / args.ciudad / "album"
    done, skipped = [], []
    for path in sorted(args.carpeta.iterdir()):
        if path.suffix.lower() not in {".png", ".jpg", ".jpeg", ".webp"}:
            continue
        item = items.get(path.stem)
        if item is None:
            skipped.append(f"{path.name}: el nombre no está en prompts.json")
            continue
        img = Image.open(path)
        try:
            if item["kind"] == "pegatina":
                result = cut_out(img)
                result.save(out_dir / f"{path.stem}.webp", "WEBP", quality=90, method=6)
            else:
                crop_to(img, SIZES[item["kind"]]).save(
                    out_dir / f"{path.stem}.webp", "WEBP", quality=84, method=6
                )
        except ValueError as e:
            skipped.append(f"{path.name}: {e}")
            continue
        done.append(item)
        print(f"{path.name} → {item['kind']} {path.stem}.webp")
    if done:
        update_album(out_dir / "album.json", done)
    for line in skipped:
        print("Sin preparar:", line, file=sys.stderr)
    print(f"{len(done)} preparadas, {len(skipped)} sin preparar.")
    return 1 if skipped else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
