"""Escribe docs/content/album-prompts-<ciudad>.md: el prompt completo de
Google Flow de cada cromo, pegatina y fondo del álbum de una ciudad, listo
para copiar y pegar.

Uso, desde la raíz del repositorio:

    python3 tools/album/prompts.py [--estilo a|b|c] [--ciudad cordoba] [--pendientes ARCHIVO.txt]

Sale de tools/album/ciudades/<ciudad>.json (qué dibuja cada cromo, pegatina
de sitio y fondo, sacado de los guiones), de tools/album/prompts.json (el
estilo elegido, las reglas y las pegatinas de temática y de nivel, que son
las mismas en todas las ciudades y se escriben con la ciudad que dice
compartidas_en), del city.json de la ciudad (el orden y el nombre de las
rutas), del título de cada parada y del album.json (el acabado que le pone
la app y las ilustraciones que ya tiene, que se marcan). Con
--pendientes escribe además, en texto plano, solo los prompts de lo que
falta, numerados y en orden, para ir copiándolos en Flow uno detrás de otro.
Antes de escribir, comprueba que cada parada tiene su cromo y que cada
pegatina existe; si no, no escribe nada.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = Path(__file__).with_name("prompts.json")
CITIES = Path(__file__).with_name("ciudades")
STYLE_NAMES = {"a": "A · Serigrafía pop", "b": "B · Linograbado y acuarela", "c": "C · Papel recortado"}
FINISH_LABELS = {"brillo": "con brillo", "plata": "plateado", "oro": "dorado",
                 "holo": "holográfico", "purpurina": "con purpurina"}
LEVELS = 5


def stop_title(md: Path) -> str:
    first = md.read_text(encoding="utf-8").splitlines()[0]
    title = re.sub(r"^# \d+ · ", "", first).replace("(opcional)", "").strip()
    return title


def stops_of(city_dir: Path, route: str) -> list[Path]:
    return sorted(
        p for p in (city_dir / route).glob("[0-9][0-9]-*.md")
        if not p.stem.startswith("00-") and "cierre" not in p.stem
    )


def shared_places(city_dir: Path) -> set[str]:
    stops = json.loads((city_dir / "places.json").read_text(encoding="utf-8"))["stops"]
    routes = defaultdict(set)
    for stop, place in stops.items():
        if place.get("ref"):
            routes[place["ref"]].add(stop.split("/")[0])
    return {ref for ref, r in routes.items() if len(r) > 1}


def out_path(city: str) -> Path:
    return ROOT / "docs" / "content" / f"album-prompts-{city}.md"


def check(shared: dict, data: dict, city_dir: Path, routes: list[dict], topics: dict[str, str]) -> list[str]:
    errors = []
    cromos = {c["stop"]: c for c in data["cromos"]}
    for stop, n in Counter(c["stop"] for c in data["cromos"]).items():
        if n > 1:
            errors.append(f"cromo repetido: {stop}")
    files = [i["file"] for k in ("cromos", "pegatinas", "fondos") for i in data[k]] + [
        p["file"] for p in shared["pegatinas"]]
    for name, n in Counter(files).items():
        if n > 1:
            errors.append(f"archivo repetido: {name}")
    wanted = set()
    for r in routes:
        for md in stops_of(city_dir, r["scripts"]):
            stop = f"{r['scripts']}/{md.stem}"
            wanted.add(stop)
            if stop not in cromos:
                errors.append(f"falta el cromo de {stop}")
            elif not cromos[stop]["file"].endswith("-" + md.stem[:2]):
                errors.append(f"{cromos[stop]['file']}: el número no es el de {stop}")
    for stop in cromos.keys() - wanted:
        errors.append(f"cromo de una parada que no existe: {stop}")
    # Las de sitio son de cada ciudad; las de temática y de nivel, comunes.
    for ids, named in (
        ({f"place:{p}" for p in shared_places(city_dir)}, {p["id"] for p in data["pegatinas"]}),
        ({f"topic:{t}" for t in topics} | {f"level:{n}" for n in range(1, LEVELS + 1)},
         {p["id"] for p in shared["pegatinas"]}),
    ):
        errors += [f"falta la pegatina {i}" for i in sorted(ids - named)]
        errors += [f"pegatina que no existe: {i}" for i in sorted(named - ids)]
    for p in data["pegatinas"] + shared["pegatinas"]:
        if p["fondo"] not in shared["fondos_de_pegatina"]:
            errors.append(f"{p['file']}: fondo desconocido {p['fondo']}")
    keys = {r["scripts"] for r in routes}
    errors += [f"{f['file']}: ruta que no existe: {f['route']}" for f in data["fondos"] if f["route"] not in keys]
    return errors


def sticker_finish(album: dict, sticker_id: str) -> str:
    for s in album.get("stickers", []):
        if s.get("id") == sticker_id and s.get("finish"):
            return s["finish"]
    kind, _, rest = sticker_id.partition(":")
    if kind == "place":
        return "holo"
    if kind == "topic":
        return "purpurina"
    return {LEVELS: "oro", LEVELS - 1: "plata"}.get(int(rest), "brillo")


def count_of(made: dict[str, int]) -> str:
    names = {"cromos": ("cromo", "cromos"), "pegatinas": ("pegatina", "pegatinas"), "fondos": ("fondo", "fondos")}
    parts = [f"{n} {names[k][n != 1]}" for k, n in made.items() if n]
    if not parts:
        return "ninguno"
    return parts[0] if len(parts) == 1 else ", ".join(parts[:-1]) + " y " + parts[-1]


def block(text: str) -> str:
    return f"```\n{text}\n```"


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--estilo", choices="abc", help="por defecto, el elegido en prompts.json")
    parser.add_argument("--ciudad", default="cordoba")
    parser.add_argument("--pendientes", type=Path, metavar="ARCHIVO", help="texto plano con los prompts de lo que falta")
    args = parser.parse_args(argv)

    shared = json.loads(DATA.read_text(encoding="utf-8"))
    data = json.loads((CITIES / f"{args.ciudad}.json").read_text(encoding="utf-8"))
    city_dir = ROOT / "content" / "cities" / args.ciudad
    city = json.loads((city_dir / "city.json").read_text(encoding="utf-8"))
    routes = [r for r in city["routes"] if r.get("scripts")]
    catalog = json.loads((ROOT / "content" / "catalog.json").read_text(encoding="utf-8"))
    topics = {t["id"]: t["name"] for t in catalog["themes"]}
    errors = check(shared, data, city_dir, routes, topics)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    # Las pegatinas de temática y de nivel se escriben con la ciudad en cuyo
    # álbum están sus ilustraciones; las demás ciudades remiten a ella.
    home = shared["compartidas_en"]
    stickers = data["pegatinas"] + (shared["pegatinas"] if args.ciudad == home else [])
    album_path = city_dir / "album" / "album.json"
    album = json.loads(album_path.read_text(encoding="utf-8")) if album_path.exists() else {}
    finishes = {c["stop"]: c.get("finish", "brillo") for c in album.get("cromos", [])}
    chosen = shared.get("estilo_elegido")
    style_key = args.estilo or chosen or "a"
    style = shared["estilos"][style_key]
    style_name = STYLE_NAMES[style_key]
    sticker_style = style
    # Una ciudad con estilo propio (su "estilo" en ciudades/<ciudad>.json) no
    # usa el común, salvo que se pida otro con --estilo.
    own = data.get("estilo") if not args.estilo else None
    if own:
        style, style_name = own["texto"], own["nombre"]
        sticker_style = own.get("pegatinas", own)["texto"]
    done = {Path(i["file"]).stem for k in ("cromos", "stickers", "pages") for i in album.get(k, []) if i.get("file")}
    items = {"cromos": data["cromos"], "pegatinas": stickers, "fondos": data["fondos"]}
    made = {k: sum(i["file"] in done for i in items[k]) for k in items}

    pending: list[tuple[str, str, str, str]] = []  # archivo, formato, qué es, prompt (con su «ojo»)

    def mark(name: str) -> str:
        return " · **ya está en la app**" if name in done else ""

    def todo(name: str, shape: str, what: str, prompt: str, ojo: str | None) -> None:
        if name not in done:
            pending.append((name, shape, what, prompt + (f"\n\n[Al revisarla: {ojo}]" if ojo else "")))

    rules = shared["reglas"]
    cromos = {c["stop"]: c for c in data["cromos"]}
    out_file = out_path(args.ciudad)

    out = [
        f"# Prompts de Flow para el álbum: {city['name']}",
        "",
        f"> Este archivo lo escribe `tools/album/prompts.py` a partir de `tools/album/ciudades/{args.ciudad}.json` "
        "y `tools/album/prompts.json`: no se edita a mano. Las reglas y el paso a paso están en la "
        "[guía del álbum](album-guide.md).",
        "",
        (f"Cada bloque es un prompt entero: se copia y se pega en Flow tal cual. {city['name']} tiene estilo propio: "
         f"los cromos y los fondos llevan el **{own['nombre']}**"
         + (f" y las pegatinas, el **{own['pegatinas']['nombre']}**" if own.get("pegatinas") else "")
         + f". {own['nota']} Está apuntado en `tools/album/ciudades/{args.ciudad}.json` (`estilo`)."
         if own else
         f"Cada bloque es un prompt entero: se copia y se pega en Flow tal cual. Llevan el estilo **{style_name}**"
         + (", el elegido en la prueba de estilos (guía, §3)." if style_key == chosen else
            ". Si en la prueba de estilos (guía, §3) se elige otro, se apunta en `prompts.json` y se vuelve a escribir "
            "este archivo.")),
        "",
        f"Al descargar cada imagen, se le pone el nombre del archivo que va delante de su prompt "
        f"(`{data['cromos'][0]['file']}.png`). "
        "El acabado lo pinta la app encima: la imagen de Flow va sin brillos, sin oro y sin marco.",
        "",
        f"En total: {count_of({k: len(v) for k, v in items.items()})}. "
        f"Ya están en la app: {count_of(made)}. Van marcados, y su prompt se queda por si hay que repetirlos.",
        "",
    ]
    if not chosen and not own:
        first = data["cromos"][0]
        out += [
            "## Prueba de estilos",
            "",
            f"Lo primero: el cromo `{first['file']}` con los tres estilos, en vertical, para elegir uno para todo el "
            f"álbum (guía, §3). Se guardan como `{first['file']}-a.png`, `{first['file']}-b.png` y "
            f"`{first['file']}-c.png`.",
            "",
        ]
        for k in "abc":
            out += [f"**{STYLE_NAMES[k]}**", "",
                    block(f"{first['motivo']}\n\n{rules['cromo']}\n\n{shared['estilos'][k]}"), ""]
    out += [
        "## Cromos",
        "",
        "Imagen **vertical**. Uno por parada; el tipo dice si es un objeto, un personaje o una escena.",
        "",
    ]
    for r in routes:
        out += [f"### {r['title']}", ""]
        for md in stops_of(city_dir, r["scripts"]):
            stop = f"{r['scripts']}/{md.stem}"
            c = cromos[stop]
            finish = finishes.get(stop, "brillo")
            note = f"cromo {FINISH_LABELS[finish]}"
            out.append(f"**`{c['file']}` · {stop_title(md)}** · {c['tipo']} · {note}{mark(c['file'])}")
            out.append("")
            if c.get("ojo"):
                out += [f"Ojo: {c['ojo']}", ""]
            prompt = f"{c['motivo']}\n\n{rules['cromo']}\n\n{style}"
            out += [block(prompt), ""]
            todo(c["file"], "VERTICAL (9:16)", f"cromo de «{r['title']}» · {stop_title(md)}", prompt, c.get("ojo"))

    out += [
        "## Pegatinas",
        "",
        "Imagen **cuadrada**, sobre un fondo de un color liso que luego se quita: así la pegatina queda recortada por la "
        "silueta del dibujo y la app le pone el borde blanco troquelado. El fondo es verde croma, o azul croma si el dibujo "
        "lleva plantas o algo verde. Si Flow no deja el fondo liso, se repite: con sombras o degradados no se recorta bien. "
        "Si pinta un borde blanco alrededor del dibujo, no hace falta repetirla: al prepararla se quita.",
        "",
    ]
    groups = [("Pegatinas de sitio", "place:"), ("Pegatinas de temática", "topic:"), ("Pegatinas de nivel", "level:")]
    for title, prefix in groups:
        group = [p for p in stickers if p["id"].startswith(prefix)]
        if not group:
            continue
        out += [f"### {title}", ""]
        for p in group:
            finish = sticker_finish(album, p["id"])
            kind, _, key = p["id"].partition(":")
            place = re.sub(rf" \({re.escape(city['name'])}\)$", "", key)
            name = {"place": place, "topic": topics.get(key, key)}.get(kind) or p.get("nombre", key)
            out.append(f"**`{p['file']}` · {name}** · pegatina {FINISH_LABELS[finish].replace('plateado', 'plateada').replace('dorado', 'dorada').replace('holográfico', 'holográfica')}{mark(p['file'])}")
            out.append("")
            if p.get("ojo"):
                out += [f"Ojo: {p['ojo']}", ""]
            rule = rules["pegatina"].replace("{fondo}", shared["fondos_de_pegatina"][p["fondo"]])
            prompt = f"{p['motivo']}\n\n{rule}\n\n{sticker_style}"
            out += [block(prompt), ""]
            todo(p["file"], "CUADRADA (1:1)", f"pegatina · {name}", prompt, p.get("ojo"))
    if args.ciudad != home:
        link = out_path(home).name
        out += ["Las pegatinas de temática y de nivel son las mismas en todas las ciudades. Sus prompts están en "
                f"[{link}]({link}).", ""]

    if data["fondos"]:
        out += ["## Fondos de página", "", "Imagen **vertical** (9:16).", ""]
    for f in data["fondos"]:
        prompt = f"{f['motivo']}\n\n{rules['fondo']}\n\n{style}"
        out += [f"**`{f['file']}`** · ruta `{f['route']}`{mark(f['file'])}", "", block(prompt), ""]
        todo(f["file"], "VERTICAL (9:16)", f"fondo de página · ruta {f['route']}", prompt, None)

    out_file.write_text("\n".join(out).rstrip() + "\n", encoding="utf-8")
    if args.pendientes:
        text = [
            f"PROMPTS QUE FALTAN DEL ÁLBUM: {city['name'].upper()}",
            f"{len(pending)} imágenes, en este orden. Estilo {style_name}.",
            "Cada prompt va entre dos líneas de ====. Se copia entero en Google Flow, con el formato que dice su "
            "cabecera, y la imagen se guarda con el nombre de archivo de la cabecera.",
            "Lo que va entre corchetes al final [Al revisarla: …] no se pega: es lo que hay que comprobar en la imagen.",
            "",
        ]
        for n, (name, shape, what, prompt) in enumerate(pending, 1):
            text += [f"==== {n}/{len(pending)} · {name}.png · {shape} · {what} ====", prompt, ""]
        args.pendientes.write_text("\n".join(text), encoding="utf-8")
        print(f"{args.pendientes}: {len(pending)} prompts que faltan.")
    print(f"{out_file.relative_to(ROOT)}: {count_of({k: len(v) for k, v in items.items()})} "
          f"(estilo {style_name}); ya en la app: {count_of(made)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
