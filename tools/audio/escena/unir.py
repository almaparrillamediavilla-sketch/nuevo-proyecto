"""Une las tomas de un bloque con varias voces en voz/<bloque>.mp3 y su .json.

Uso: python3 tools/audio/escena/unir.py <carpeta> <bloque> <config.json>
(la de «Córdoba en Navidad» es planes/navidad-unir-02.json). Después, ruta.py
mezcla el bloque como cualquier otro.
config: {"pieces": [{"name": "02-00-narrador", "speaker": "Narrador"}, ...],
         "gaps": [segundos entre la toma i y la i+1, ...],
         "level": LUFS a los que se iguala cada toma (opcional)}
Las tomas están en <carpeta>/piezas/<name>.mp3 y .json (con words). Se unen
enteras, con silencio entre ellas; las palabras se desplazan a su sitio.
"""
import json, subprocess, sys

folder, bid, cfg = sys.argv[1], sys.argv[2], json.load(open(sys.argv[3]))
pieces, gaps = cfg['pieces'], cfg['gaps']
assert len(gaps) == len(pieces) - 1


def lufs(path):
    import re
    o = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', 'ebur128', '-f', 'null', '-'],
                       capture_output=True, text=True).stderr
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', o)[-1])


def dur(path):
    """Duración decodificada: la de ffprobe cuenta el relleno del MP3 y, sumada
    toma a toma, retrasaría las palabras hasta medio segundo."""
    pcm = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 's16le', '-ac', '1',
                          '-ar', '44100', '-'], capture_output=True, check=True).stdout
    return len(pcm) / 2 / 44100


inputs, filters, words, meta, t = [], [], [], [], 0.0
for i, p in enumerate(pieces):
    path = f'{folder}/piezas/{p["name"]}.mp3'
    d = json.load(open(f'{folder}/piezas/{p["name"]}.json'))
    length = dur(path)
    inputs += ['-i', path]
    gain = ''
    if cfg.get('level') is not None:
        gain = f",volume={cfg['level'] - lufs(path):.2f}dB"
        entry_gain = round(cfg['level'] - lufs(path), 2)
    filters.append(f'[{i}:a]aresample=44100,aformat=channel_layouts=mono{gain}[a{i}]')
    for w in d['words']:
        words.append(dict(w, start=round(w['start'] + t, 3), end=round(w['end'] + t, 3)))
    entry = {'speaker': p['speaker'], 'generation': d['generation'], 'start': round(t, 3),
             'end': round(t + length, 3)}
    if cfg.get('level') is not None:
        entry['gain_db'] = entry_gain
    if d.get('timing') == 'scribe':
        entry['timing'] = {'model': 'eleven_scribe_v1', 'generation': d['scribe']}
    meta.append(entry)
    t += length
    if i < len(gaps):
        words.append({'text': ' ', 'type': 'spacing', 'start': round(t, 3), 'end': round(t + gaps[i], 3)})
        t += gaps[i]

chain = ''
for i in range(len(pieces)):
    chain += f'[a{i}]'
    if i < len(gaps):
        filters.append(f'anullsrc=r=44100:cl=mono,atrim=0:{gaps[i]}[s{i}]')
        chain += f'[s{i}]'
filters.append(f'{chain}concat=n={2 * len(pieces) - 1}:v=0:a=1[out]')
out = f'{folder}/voz/{bid}.mp3'
subprocess.run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', *inputs, '-filter_complex',
                ';'.join(filters), '-map', '[out]', '-c:a', 'libmp3lame', '-b:a', '320k', out], check=True)
gtxt = ', '.join(f'{g:g}'.replace('.', ',') for g in gaps)
json.dump({'generation': None, 'words': words, 'duration': round(dur(out), 3), 'pieces': meta,
           'joined': f'{len(pieces)} tomas unidas con silencios de {gtxt} s'
                     + (f", cada una igualada a {cfg['level']:g} LUFS" if cfg.get('level') is not None else '')},
          open(f'{folder}/voz/{bid}.json', 'w'), ensure_ascii=False)
print(bid, round(dur(out), 2), 's,', len(words), 'palabras')
