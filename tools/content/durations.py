"""Calcula la duración de cada guion de una ruta y la escribe en su cabecera.

Uso: python3 tools/content/durations.py content/cities/cordoba/<ruta> [...]

Cuenta las palabras del texto locutado (las citas `>`), sin las indicaciones
de locución entre corchetes ni el marcado, y estima la duración a 150
palabras por minuto, sin contar pausas. Reescribe la fila «Duración
estimada» de cada archivo y muestra el total de la ruta. Si un guion tiene
versiones (apartados `###` con «versión» en el título, como el cierre largo y
el corto), solo cuenta la más larga: suena una u otra.
"""
import pathlib
import re
import sys

WPM = 150
ROW = re.compile(r'^\| Duración estimada \|.*\|$', re.M)


def spoken_words(markdown: str) -> int:
    parts = re.split(r'^(?=### )', markdown, flags=re.M)
    versions = [p for p in parts if re.match(r'### .*versi[oó]n', p, re.I)]
    if len(versions) > 1:
        rest = [p for p in parts if p not in versions]
        return sum(map(_words, rest)) + max(map(_words, versions))
    return _words(markdown)


def _words(markdown: str) -> int:
    words = 0
    for line in markdown.splitlines():
        if not line.startswith('>'):
            continue
        text = line.lstrip('>').strip()
        text = re.sub(r'^\*\*[^*:]+:\*\*', '', text)  # personaje
        text = re.sub(r'\[[^\]]*\](?!\()', '', text)  # indicaciones
        text = re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', text)  # enlaces
        text = re.sub(r'[*_`«»"“”]', '', text)
        words += len(re.findall(r'\w+', text))
    return words


def label(words: int) -> str:
    seconds = round(words / WPM * 60 / 5) * 5
    return (f'≈ {seconds // 60} min {seconds % 60:02d} s ({words} palabras a {WPM} '
            'por minuto, sin contar pausas)')


def main(dirs):
    for d in map(pathlib.Path, dirs):
        total = 0
        for f in sorted(d.glob('*.md')):
            if f.name == 'README.md':
                continue
            text = f.read_text(encoding='utf-8')
            words = spoken_words(text)
            total += words
            if not ROW.search(text):
                print(f'  {f.name}: sin fila «Duración estimada»', file=sys.stderr)
                continue
            f.write_text(ROW.sub(f'| Duración estimada | {label(words)} |', text), encoding='utf-8')
            print(f'  {f.name}: {label(words)}')
        print(f'{d.name}: {total} palabras, unos {round(total / WPM)} min de audio')


if __name__ == '__main__':
    main(sys.argv[1:])
