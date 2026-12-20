"""Mezcla de una ruta grabada: voz, ambientes, música y efectos, según su plan.

Uso: python3 tools/audio/escena/ruta.py <plan.json> <bloques.json> <carpeta> [bloque…]

- plan.json: lo que pide el guion sonoro de la ruta (planes/<ruta>.json).
- bloques.json: los párrafos de cada bloque, como los exporta la app
  (test/export_blocks_test.dart con BLOCKS_ROUTE).
- carpeta: voz/<bloque>.mp3 y voz/<bloque>.json (con `words`: las palabras
  con tiempos de ElevenLabs, de la toma o de eleven_scribe_v1) y sonido/ con
  los archivos que nombra el plan.

Es la generalización de faroles.py. La voz no se recorta ni se reordena: solo
se abren silencios (para un efecto o una pausa que pide el guion), siempre en
una pausa que ya tenía la toma. Escribe en out/ cada bloque y out/cortes.json
con los inicios y finales de cada párrafo ya desplazados (los del manifiesto).
Se para si un corte entre párrafos no cae en silencio de la voz.

El plan:
  "sources": {nombre: {"file", "level" (LUFS), "loop" (bool)}}
  "blocks": {bloque: {
      "beds": [{"src", "from", "to", "fade_in", "fade_out", "cut"}],
      "fx":   [{"after": [palabra, n], "src", "gap"} o {"at": segundos, "src"}],
      "gaps": [{"after": [palabra, n], "gap"}],
      "lead": segundos de ambiente antes de la voz (si no, LEAD),
      "tail": segundos de ambiente tras la voz (si no, TAIL),
      "quiet": umbral de silencio de la toma (si no, "-45dB"),
      "cut_noise": umbral con que se comprueba que los cortes entre párrafos
               caen en silencio de la voz (si no, "-40dB"),
      "breath": true si el narrador respira en las pausas entre párrafos: la
               respiración pasa al párrafo siguiente y el corte cae en el
               silencio más largo de la pausa, aunque sea corto (0,1 s)}}
  Los tres sirven para un bloque cuyo narrador respira en las pausas.
  Un efecto con "at" suena en ese segundo de la mezcla, sin abrir silencio:
  sirve para uno que va antes de la voz, dentro de "lead".
  Un punto ("from", "to") es "start", "end", {"before": [palabra, n]} o
  {"after": [palabra, n]}: la n-ésima palabra hablada que, sin signos,
  coincide (con mayúsculas) con la dada. "before" es el comienzo de la palabra;
  "after", la mitad de la pausa que la sigue, antes del silencio que se abra.
"""
import json
import os
import re
import subprocess
import sys

LEAD, TAIL = 1.5, 1.8                    # ambiente antes y después de la voz (s)
VOICE = -19.0                            # nivel de la voz (LUFS) antes de normalizar


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, check=True)


def loudness(path):
    out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', 'ebur128',
               '-f', 'null', '-']).stderr
    return float(re.findall(r'I:\s+(-?[0-9.]+) LUFS', out)[-1])


def dur(path):
    return float(run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                      '-of', 'csv=p=0', path]).stdout)


def decoded(path):
    """Duración real una vez decodificado (sin el relleno del MP3)."""
    pcm = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 's16le', '-ac', '1',
                          '-ar', '44100', '-'], capture_output=True, check=True).stdout
    return len(pcm) / 2 / 44100


def silences(path, noise='-45dB', d=0.1):
    out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af',
               f'silencedetect=n={noise}:d={d}', '-f', 'null', '-']).stderr
    s = [float(x) for x in re.findall(r'silence_start: (-?[0-9.]+)', out)]
    e = [float(x) for x in re.findall(r'silence_end: ([0-9.]+)', out)]
    return list(zip(s, e + [dur(path)] * (len(s) - len(e))))


def norm(text):
    return re.sub(r'[^\w]', '', text)


def spoken(words):
    """Las palabras habladas: sin las indicaciones entre corchetes, que
    ElevenLabs a veces parte en dos («[deep», «voice]»)."""
    out, inside = [], False
    for w in words:
        if w['type'] != 'word':
            continue
        t = w['text']
        if inside or t.startswith('['):
            inside = not t.endswith(']')
            continue
        out.append(w)
    return out


VOCAL = re.compile(r'laugh|sigh|gasp|breath|chuckl|giggl')


def vocal_leads(words):
    """Para cada palabra hablada que va justo detrás de una indicación que
    suena («[laughs]», «[sighs]»), dónde empieza esa indicación: la risa es
    parte del párrafo que abre y el corte tiene que ir antes de ella."""
    leads, pending, tag, tag_start, inside = {}, None, '', 0.0, False
    for w in words:
        if w['type'] != 'word':
            continue
        t = w['text']
        if inside or t.startswith('['):
            if not inside:
                tag, tag_start = t, w['start']
            else:
                tag += ' ' + t
            inside = not t.endswith(']')
            if not inside and VOCAL.search(tag):
                pending = tag_start if pending is None else min(pending, tag_start)
            continue
        if pending is not None:
            leads[id(w)] = pending
        pending = None
    return leads


def paragraph_times(paragraphs, toks, leads=None):
    starts, ends, i = [], [], 0
    for p in paragraphs:
        ws = p.split()
        a, b = toks[i], toks[i + len(ws) - 1]
        assert norm(a['text']) == norm(ws[0]) and norm(b['text']) == norm(ws[-1]), \
            (p[:40], a['text'], b['text'])
        starts.append(min(a['start'], (leads or {}).get(id(a), a['start'])))
        ends.append(b['end'])
        i += len(ws)
    assert i == len(toks), f'{len(toks) - i} palabras de más en la toma'
    return starts, ends


def render(inputs, filters, path, total):
    script = path + '.filter.txt'
    open(script, 'w').write(';\n'.join(filters))
    cmd = ['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error']
    for src in inputs:
        cmd += ['-i', src]
    run(cmd + ['-filter_complex_script', script, '-map', '[out]', '-c:a', 'pcm_s16le', path])
    os.remove(script)
    assert abs(dur(path) - total) < 0.01, f'{path}: {dur(path):.2f} s en vez de {total:.2f}'
    return path


def mix_block(bid, plan, sources, paragraphs):
    take = f'voz/{bid}.mp3'
    words = json.load(open(f'voz/{bid}.json'))['words']
    toks = spoken(words)
    starts, ends = paragraph_times(paragraphs, toks, vocal_leads(words))
    quiet = silences(take, noise=plan.get('quiet', '-45dB'))
    raw = decoded(take)
    # Los tiempos de palabra a veces alargan la última palabra de un párrafo
    # sobre la pausa: el final se lleva al comienzo real del silencio. No vale
    # un silencio que acaba antes de que empiece esa última palabra (un «Esta.»
    # corto tras una pausa): el corte quedaría delante de ella.
    lasts, i = [], 0
    for p in paragraphs:
        i += len(p.split())
        lasts.append(toks[i - 1]['start'])
    for k in range(1, len(starts)):
        near = [q for q in quiet if q[1] > max(ends[k - 1] - 0.6, lasts[k - 1])
                and q[0] < starts[k] + 0.15]
        if near:
            q = max(near, key=lambda q: q[1] - q[0])
            ends[k - 1] = min(ends[k - 1], q[0])
            if plan.get('breath') and q[1] < starts[k]:
                starts[k] = q[1]
            starts[k] = max(starts[k], q[1])

    def word(ref):
        text, nth = ref
        hits = [i for i, w in enumerate(toks) if norm(w['text']) == norm(text)]
        assert len(hits) >= nth, f'{bid}: «{text}» sale {len(hits)} veces, no {nth}'
        return hits[nth - 1]

    def pause_after(ref):
        """Mitad de la pausa de la toma que sigue a la palabra."""
        i = word(ref)
        a = toks[i]['end'] - 0.8
        b = toks[i + 1]['start'] if i + 1 < len(toks) else raw
        best = max(quiet, key=lambda q: min(q[1], b) - max(q[0], a))
        assert min(best[1], b) - max(best[0], a) > 0.1, f'{bid}: sin pausa tras {ref}'
        return (best[0] + best[1]) / 2

    inserts = []                          # (instante en la toma, segundos que se abren)
    effects = []                          # (instante en la toma, fuente)
    fixed = []                            # (instante en la mezcla, fuente)
    for f in plan.get('fx', []):
        if 'at' in f:
            fixed.append((f['at'], f['src']))
            continue
        t = pause_after(f['after'])
        if f.get('gap', 0):
            inserts.append((t, f['gap']))
        effects.append((t, f['src']))
    for g in plan.get('gaps', []):
        inserts.append((pause_after(g['after']), g['gap']))
    inserts.sort()

    def at(t, after_gap=True):
        """Instante de la mezcla que corresponde al instante `t` de la toma."""
        return lead + t + sum(g for p, g in inserts if p < t or (after_gap and p == t))

    lead, tail = plan.get('lead', LEAD), plan.get('tail', TAIL)
    voice_end = at(raw)
    total = voice_end + tail

    def point(spec, edge):
        if spec == 'start':
            return 0.0
        if spec == 'end':
            return total
        if 'before' in spec:
            i = word(spec['before'])
            prev = toks[i - 1]['end'] if i else 0.0
            # Un ambiente que entra lo hace en la pausa; uno que sale se ha ido
            # justo antes de la palabra.
            return at((prev + toks[i]['start']) / 2) if edge == 'in' else at(toks[i]['start']) - 0.1
        return at(pause_after(spec['after']), after_gap=False)

    os.makedirs('out', exist_ok=True)
    # Voz: trozos entre los silencios abiertos, empalmados con silencio exacto.
    vg = VOICE - loudness(take)
    cuts = [0.0] + [p for p, _ in inserts] + [raw]
    gaps = [lead] + [g for _, g in inserts] + [tail]
    n = len(cuts) - 1
    filters = [f'[0:a]volume={vg:.2f}dB,aformat=sample_rates=44100:channel_layouts=mono,'
               f'asplit={n}' + ''.join(f'[vs{k}]' for k in range(n))]
    parts = []
    for k, g in enumerate(gaps):
        filters.append(f'anullsrc=r=44100:cl=mono,atrim=0:{g:.3f}[g{k}]')
        parts.append(f'[g{k}]')
        if k < n:
            a, b = cuts[k], cuts[k + 1]
            filters.append(f'[vs{k}]atrim={a:.3f}:{b:.3f},asetpts=PTS-STARTPTS,'
                           f'afade=t=in:d=0.01,afade=t=out:st={b - a - 0.01:.3f}:d=0.01[v{k}]')
            parts.append(f'[v{k}]')
    filters.append(''.join(parts) + f'concat=n={len(parts)}:v=0:a=1,aformat=channel_layouts=stereo[out]')
    voice = render([take], filters, f'out/{bid}.voz.wav', total)

    # Cada ambiente o música, en su propia pista de la duración del bloque
    # (en una sola pasada, ffmpeg 6.1 cortaba la mezcla en el primer silencio).
    tracks, placed = [], []
    for k, bed in enumerate(plan.get('beds', [])):
        src = sources[bed['src']]
        path = f'sonido/{src["file"]}'
        a, b = point(bed['from'], 'in'), point(bed['to'], 'out')
        assert b > a + 1, f'{bid}: {bed} dura {b - a:.2f} s'
        fi = bed.get('fade_in', min(lead, LEAD) if bed['from'] == 'start' else 2.0)
        fo = 0.04 if bed.get('cut') else bed.get('fade_out', tail if bed['to'] == 'end' else 2.0)
        if bed['to'] == 'end':
            fo, b = tail, total
            fade_at = voice_end
        else:
            fade_at = b - fo
        length = decoded(path)
        loop = f'aloop=loop=-1:size={round(length * 44100)},' if src.get('loop') or length < b - a else ''
        # El trozo se hace aparte y luego se coloca entre silencios: con aloop,
        # adelay y apad en una misma cadena, ffmpeg 6.1 perdía audio.
        piece = render([path], [
            f'[0:a]aformat=sample_rates=44100:channel_layouts=stereo,{loop}'
            f'atrim=0:{b - a:.3f},asetpts=PTS-STARTPTS,'
            f'volume={src["level"] - loudness(path):.2f}dB,afade=t=in:d={fi:.3f},'
            f'afade=t=out:st={fade_at - a:.3f}:d={fo:.3f},apad=whole_dur={b - a:.3f},'
            f'atrim=0:{b - a:.3f}[out]'], f'out/{bid}.piece{k}.wav', b - a)
        filters, parts = [], []
        if a > 0.001:
            filters.append(f'anullsrc=r=44100:cl=stereo,atrim=0:{a:.3f}[pre]')
            parts.append('[pre]')
        parts.append('[0:a]')
        if total - b > 0.001:
            filters.append(f'anullsrc=r=44100:cl=stereo,atrim=0:{total - b:.3f}[post]')
            parts.append('[post]')
        filters.append(''.join(parts) + f'concat=n={len(parts)}:v=0:a=1[out]')
        tracks.append(render([piece], filters, f'out/{bid}.bed{k}.wav', total))
        os.remove(piece)
        placed.append(dict(src=bed['src'], start=round(a, 3), end=round(b, 3)))

    inputs = [voice] + tracks
    filters = ['[0:a]asplit=2[voice][sc]']
    if tracks:
        beds = ''.join(f'[{k + 1}:a]' for k in range(len(tracks)))
        filters.append(f'{beds}amix=inputs={len(tracks)}:normalize=0,apad=whole_dur={total:.3f}[beds]')
        filters.append('[beds][sc]sidechaincompress=threshold=0.02:ratio=4:attack=60:release=700[ducked]')
        mixed = ['[voice]', '[ducked]']
    else:
        filters.append('[sc]anullsink')
        mixed = ['[voice]']
    fx_placed = []
    placements = [(at(t, after_gap=False) + 0.05, name) for t, name in effects] + fixed
    for k, (start, name) in enumerate(placements):
        src = sources[name]
        path = f'sonido/{src["file"]}'
        fx_placed.append(dict(src=name, at=round(start, 3)))
        inputs.append(path)
        filters.append(f'[{len(inputs) - 1}:a]aformat=sample_rates=44100:channel_layouts=stereo,'
                       f'volume={src["level"] - loudness(path):.2f}dB,'
                       f'adelay={round(start * 1000)}:all=1[fx{k}]')
        mixed.append(f'[fx{k}]')
    filters.append(''.join(mixed) + f'amix=inputs={len(mixed)}:normalize=0:duration=longest,'
                   f'apad=whole_dur={total:.3f},atrim=0:{total:.3f}[out]')
    pre = render(inputs, filters, f'out/{bid}.wav', total)

    # Ganancia hasta -17 LUFS; los pocos picos que pasarían de -1.5 dBTP los
    # recoge un limitador rápido (sin retraso: la línea de tiempo no se mueve).
    err = run(['ffmpeg', '-hide_banner', '-nostats', '-i', pre, '-af',
               'loudnorm=I=-17:TP=-1.5:LRA=11:print_format=json', '-f', 'null', '-']).stderr
    m = json.loads(err[err.rindex('{'):err.rindex('}') + 1])
    gain = -17 - float(m['input_i'])
    final = f'out/{bid}.mp3'
    ceiling = -2.0
    while True:
        run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', pre, '-af',
             f'volume={gain:.2f}dB,alimiter=limit={10 ** (ceiling / 20):.4f}:attack=5:release=60:'
             f'level=disabled:latency=1', '-c:a', 'libmp3lame', '-b:a', '160k', '-ar', '44100', final])
        out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', final, '-af', 'ebur128=peak=true',
                   '-f', 'null', '-']).stderr
        tp = float(re.findall(r'Peak:\s+(-?[0-9.]+) dBFS', out)[-1])
        if tp <= -1.5:
            break
        ceiling -= 0.5
    starts = [round(at(s), 3) for s in starts]
    ends = [round(at(e), 3) for e in ends]
    # La app corta cada párrafo a mitad de la pausa entre dos: tiene que caer
    # en silencio de la voz.
    voice_quiet = silences(voice, noise=plan.get('cut_noise', '-40dB'),
                           d=0.1 if plan.get('breath') else 0.15)
    for k in range(1, len(starts)):
        x = (ends[k - 1] + starts[k]) / 2
        assert any(a + 0.03 <= x <= b - 0.03 for a, b in voice_quiet), f'{bid}: corte {x:.2f} con voz'
    if not os.environ.get('KEEP'):
        for path in [pre, voice] + tracks:
            os.remove(path)

    print(f'{bid}: {dur(final):.1f} s, {len(placed)} fondos, {len(placements)} efectos, '
          f'{gain:+.2f} dB, techo {ceiling} dBFS, pico real {tp} dBTP')
    return dict(duration=round(dur(final), 3), starts=starts, ends=ends,
                inserts=[[round(p, 3), g] for p, g in inserts], beds=placed, effects=fx_placed,
                voice_gain_db=round(vg, 2), final_gain_db=round(gain, 2), limiter_ceiling_dbfs=ceiling)


if __name__ == '__main__':
    plan = json.load(open(sys.argv[1]))
    blocks = json.load(open(sys.argv[2]))
    os.chdir(sys.argv[3])
    only = sys.argv[4:]
    path = 'out/cortes.json'
    result = json.load(open(path)) if only and os.path.exists(path) else {}
    for bid, p in plan['blocks'].items():
        if not only or bid in only:
            result[bid] = mix_block(bid, p, plan['sources'], blocks[bid])
    json.dump(result, open(path, 'w'), ensure_ascii=False, indent=1)
