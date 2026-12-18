"""Mezcla la intro de la app: narrador por escenas, ambiente, música y efectos.

Uso: python3 tools/audio/escena/intro.py <planes/intro.json> <carpeta>

En la carpeta: voz/intro.mp3 (la toma de ElevenLabs), voz/intro.json (sus
palabras con tiempos, `words`) y, en sonido/, los archivos que nombra el plan.
Con "remove", quita de la toma un tramo entre dos silencios (una frase que ya
no vale) sin tocar nada más. Con "append", pega detrás una frase grabada
aparte con la misma voz (su mp3 y su json de palabras, también en voz/).

Escribe out/intro.mp3 y out/escenas.json. Van a content/intro/audio/: el
audio tal cual y escenas.json en la clave «intro» de manifest.json, que es lo
que lee la app:
  scenes: id, start (cuando la pantalla pasa a la escena), speech [inicio, fin
          de la voz] y text (lo que dice, para los subtítulos)
  cues:   id y at: el segundo de la mezcla en que el narrador dice cada palabra
          que anima algo en la pantalla (y en que suena su efecto, si lo lleva)
  duration

Como ruta.py, la voz no se recorta ni se reordena: entre escenas solo se abre
silencio, siempre dentro de una pausa que ya tenía la toma (se para si no la
encuentra). En ese silencio cambia la pantalla y suena el efecto de la escena.
"""
import json
import os
import re
import subprocess
import sys

VOICE = -19.0          # nivel de la voz (LUFS) antes de normalizar
TARGET = -17.0         # nivel final, el de las rutas


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, check=True)


def loudness(path):
    out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', 'ebur128',
               '-f', 'null', '-']).stderr
    return float(re.findall(r'I:\s+(-?[0-9.]+) LUFS', out)[-1])


def duration(path):
    return float(run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                      '-of', 'csv=p=0', path]).stdout)


def silences(path, noise='-45dB', d=0.12):
    out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af',
               f'silencedetect=noise={noise}:d={d}', '-f', 'null', '-']).stderr
    starts = [float(x) for x in re.findall(r'silence_start: (-?[0-9.]+)', out)]
    ends = [float(x) for x in re.findall(r'silence_end: ([0-9.]+)', out)]
    return list(zip(starts, ends + [duration(path)] * (len(starts) - len(ends))))


def bare(text):
    return re.sub(r'[^\wáéíóúüñÁÉÍÓÚÜÑ]', '', text)


plan = json.load(open(sys.argv[1]))
os.chdir(sys.argv[2])
take = 'voz/intro.mp3'
words = [w for w in json.load(open('voz/intro.json'))['words'] if not w['text'].startswith('[')]
src = plan['sources']
os.makedirs('out', exist_ok=True)

# "remove": tramos de la toma que se quitan, en segundos de la toma, siempre de
# un silencio de verdad a otro (las palabras de dentro se van y las de después
# se adelantan). La puntuación con que acababa lo quitado pasa a la palabra de
# antes, para los subtítulos.
cutouts = sorted((r['from'], r['to']) for r in plan.get('remove', []))
if cutouts:
    short = silences(take, noise='-50dB', d=0.03)
    for a, b in cutouts:
        for x in (a, b):
            assert any(p <= x <= q for p, q in short), f'el corte en {x} no cae en silencio'
    raw0 = duration(take)
    keep, t0 = [], 0.0
    for a, b in cutouts:
        keep.append((t0, a))
        t0 = b
    keep.append((t0, raw0))
    filters = [f'[0:a]asplit={len(keep)}' + ''.join(f'[k{i}]' for i in range(len(keep)))]
    for i, (a, b) in enumerate(keep):
        filters.append(f'[k{i}]atrim={a:.3f}:{b:.3f},asetpts=PTS-STARTPTS,'
                       f'afade=t=in:d=0.01,afade=t=out:st={b - a - 0.01:.3f}:d=0.01[c{i}]')
    filters.append(''.join(f'[c{i}]' for i in range(len(keep))) + f'concat=n={len(keep)}:v=0:a=1[out]')
    run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', take,
         '-filter_complex', ';'.join(filters), '-map', '[out]', 'out/toma-editada.wav'])
    take = 'out/toma-editada.wav'

    def shift(t):
        return t - sum(b - a for a, b in cutouts if t >= b)

    kept = []
    for w in words:
        inside = [(a, b) for a, b in cutouts if a <= w['start'] < b]
        if inside:
            end = re.search(r'[.?!…]+$', w['text'])
            if end and kept and not re.search(r'[.?!…]$', kept[-1]['text']):
                kept[-1]['text'] = re.sub(r'[,;:]?$', end.group(0), kept[-1]['text'], count=1)
            continue
        kept.append(dict(w, start=shift(w['start']), end=shift(w['end'])))
    words = kept

# "append": tomas sueltas de la misma voz (una frase nueva grabada aparte) que
# se pegan detrás de la toma, ya cortada, con la misma sonoridad que ella; sus
# palabras siguen a las de la toma.
extra = plan.get('append', [])
if extra:
    base = loudness(take)
    t = duration(take)
    filters = ['[0:a]aformat=sample_rates=44100:channel_layouts=mono[a0]']
    for i, x in enumerate(extra, 1):
        filters.append(f'[{i}:a]aformat=sample_rates=44100:channel_layouts=mono,'
                       f'volume={base - loudness(x["take"]):.2f}dB[a{i}]')
        for w in json.load(open(x['words']))['words']:
            if not w['text'].startswith('['):
                words.append(dict(w, start=w['start'] + t, end=w['end'] + t))
        t += duration(x['take'])
    filters.append(''.join(f'[a{i}]' for i in range(len(extra) + 1)) +
                   f'concat=n={len(extra) + 1}:v=0:a=1[out]')
    cmd = ['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', take]
    for x in extra:
        cmd += ['-i', x['take']]
    run(cmd + ['-filter_complex', ';'.join(filters), '-map', '[out]', 'out/toma-unida.wav'])
    take = 'out/toma-unida.wav'


def find(spec):
    word, n = spec
    hits = [w for w in words if bare(w['text']) == word]
    assert len(hits) >= n, f'no está la palabra {spec}'
    return hits[n - 1]


# Dónde se corta la toma: en la pausa que hay justo antes de la primera
# palabra de cada escena (la mitad del silencio de verdad, no el de los tiempos).
quiet = silences(take)
firsts = [find(s['from']) for s in plan['scenes']]
cuts = []
for s, w in zip(plan['scenes'][1:], firsts[1:]):
    prev = words[words.index(w) - 1]
    pause = [(a, b) for a, b in quiet if a < w['start'] + 0.15 and b > prev['end'] - 0.6]
    assert pause, f'{s["id"]}: no hay pausa antes de «{w["text"]}»'
    a, b = max(pause, key=lambda p: min(p[1], w['start'] + 0.15) - max(p[0], prev['end'] - 0.6))
    cuts.append((a + b) / 2)
gaps = [s.get('gap', 0.0) for s in plan['scenes'][1:]]
lead, tail = plan['lead'], plan['tail']
raw = duration(take)


def at(t):
    """Segundo de la mezcla al que va a parar el segundo t de la toma."""
    return lead + t + sum(g for c, g in zip(cuts, gaps) if t >= c)


speech_end = max(w['end'] for w in words)
total = at(speech_end) + tail

# Voz con los silencios abiertos.
bounds = [0.0] + cuts + [raw]
pads = [lead] + gaps + [0.0]
vg = VOICE - loudness(take)
filters = [f'[0:a]volume={vg:.2f}dB,aformat=sample_rates=44100:channel_layouts=mono,'
           f'asplit={len(bounds) - 1}' + ''.join(f'[vs{k}]' for k in range(len(bounds) - 1))]
parts = []
for k in range(len(bounds) - 1):
    filters.append(f'anullsrc=r=44100:cl=mono,atrim=0:{pads[k]:.3f}[g{k}]')
    a, b = bounds[k], bounds[k + 1]
    # "voice_gain": dB de más para una escena dicha en voz baja.
    boost = plan['scenes'][k].get('voice_gain', 0.0)
    filters.append(f'[vs{k}]atrim={a:.3f}:{b:.3f},asetpts=PTS-STARTPTS,volume={boost:.1f}dB,'
                   f'afade=t=in:d=0.01,afade=t=out:st={b - a - 0.01:.3f}:d=0.01[v{k}]')
    parts += [f'[g{k}]', f'[v{k}]']
filters.append(''.join(parts) + f'concat=n={len(parts)}:v=0:a=1,apad=whole_dur={total:.3f},'
               f'atrim=0:{total:.3f},aformat=channel_layouts=stereo[out]')
run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', take,
     '-filter_complex', ';'.join(filters), '-map', '[out]', 'out/voz.wav'])

# Escenas para la app.
scene_start = [0.0] + [at(c) - g for c, g in zip(cuts, gaps)]
scenes = []
for k, s in enumerate(plan['scenes']):
    first = words.index(firsts[k])
    last = words.index(firsts[k + 1]) - 1 if k + 1 < len(firsts) else len(words) - 1
    text = ' '.join(w['text'] for w in words[first:last + 1])
    # El final de la última palabra a veces se mete en la pausa: no pasa del corte.
    end = min(words[last]['end'], cuts[k] - 0.001) if k < len(cuts) else words[last]['end']
    scenes.append(dict(id=s['id'], start=round(scene_start[k], 3),
                       speech=[round(at(words[first]['start']), 3), round(at(end), 3)],
                       text=text))

# Ambiente y música, cada uno en su pista, que se aparta sola bajo la voz.
beds = []
for k, bed in enumerate(plan['beds']):
    s = src[bed['src']]
    path = f'sonido/{s["file"]}'
    a = bed.get('from', 0.0)
    if 'from_scene' in bed:
        a = next(x['start'] for x in scenes if x['id'] == bed['from_scene'])
    length = total - a
    loop = f'aloop=loop=-1:size={round(duration(path) * 44100)},' if s.get('loop') else ''
    fo = tail - 0.4
    run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', path, '-filter_complex',
         f'[0:a]aformat=sample_rates=44100:channel_layouts=stereo,{loop}'
         f'atrim=0:{length:.3f},asetpts=PTS-STARTPTS,volume={s["level"] - loudness(path):.2f}dB,'
         f'afade=t=in:d={bed["fade_in"]:.3f},afade=t=out:st={length - fo:.3f}:d={fo:.3f},'
         f'adelay={round(a * 1000)}:all=1,apad=whole_dur={total:.3f},atrim=0:{total:.3f}[out]',
         '-map', '[out]', f'out/bed{k}.wav'])
    beds.append(f'out/bed{k}.wav')

# Efectos: los fijos, el de cada escena (en su silencio) y los sellos.
effects = [(f['at'], f['src']) for f in plan.get('fx', [])]
for s, sc in zip(plan['scenes'], scenes):
    if 'fx' in s:
        effects.append((sc['start'] + 0.15, s['fx']))
cues = []
for c in plan.get('cues', []):
    t = round(at(find(c['word'])['start']), 3)
    cues.append(dict(id=c['id'], at=t))
    if 'fx' in c:
        effects.append((t, c['fx']))

inputs = ['out/voz.wav'] + beds
filters = ['[0:a]asplit=2[voice][sc]',
           ''.join(f'[{k + 1}:a]' for k in range(len(beds))) +
           f'amix=inputs={len(beds)}:normalize=0[beds]',
           '[beds][sc]sidechaincompress=threshold=0.02:ratio=4:attack=60:release=700[ducked]']
mixed = ['[voice]', '[ducked]']
for k, (t, name) in enumerate(effects):
    path = f'sonido/{src[name]["file"]}'
    inputs.append(path)
    filters.append(f'[{len(inputs) - 1}:a]aformat=sample_rates=44100:channel_layouts=stereo,'
                   f'volume={src[name]["level"] - loudness(path):.2f}dB,'
                   f'adelay={round(t * 1000)}:all=1[fx{k}]')
    mixed.append(f'[fx{k}]')
filters.append(''.join(mixed) + f'amix=inputs={len(mixed)}:normalize=0:duration=longest,'
               f'apad=whole_dur={total:.3f},atrim=0:{total:.3f}[out]')
cmd = ['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error']
for i in inputs:
    cmd += ['-i', i]
run(cmd + ['-filter_complex', ';'.join(filters), '-map', '[out]', 'out/mezcla.wav'])

# Ganancia hasta el nivel de las rutas y limitador rápido para los picos.
err = run(['ffmpeg', '-hide_banner', '-nostats', '-i', 'out/mezcla.wav', '-af',
           f'loudnorm=I={TARGET}:TP=-1.5:LRA=11:print_format=json', '-f', 'null', '-']).stderr
gain = TARGET - float(json.loads(err[err.rindex('{'):err.rindex('}') + 1])['input_i'])
ceiling = -2.0
while True:
    run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', 'out/mezcla.wav', '-af',
         f'volume={gain:.2f}dB,alimiter=limit={10 ** (ceiling / 20):.4f}:attack=5:release=60:'
         f'level=disabled:latency=1', '-c:a', 'libmp3lame', '-b:a', '160k', '-ar', '44100',
         'out/intro.mp3'])
    out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', 'out/intro.mp3', '-af',
               'ebur128=peak=true', '-f', 'null', '-']).stderr
    if float(re.findall(r'Peak:\s+(-?[0-9.]+) dBFS', out)[-1]) <= -1.5:
        break
    ceiling -= 0.5

# Los cambios de escena caen en silencio de la voz.
voice_quiet = silences('out/voz.wav', noise='-40dB', d=0.15)
for sc in scenes[1:]:
    x = sc['start']
    assert any(a <= x + 0.02 and x + 0.3 <= b for a, b in voice_quiet), f'{sc["id"]}: cambio con voz'

json.dump(dict(duration=round(duration('out/intro.mp3'), 3), scenes=scenes, cues=cues),
          open('out/escenas.json', 'w'), ensure_ascii=False, indent=1)
print(json.dumps(dict(scenes=[(s['id'], s['start'], s['speech']) for s in scenes], cues=cues,
                      effects=sorted((round(t, 2), n) for t, n in effects)), ensure_ascii=False))
