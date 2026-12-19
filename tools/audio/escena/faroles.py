"""Mezcla «A la luz de los faroles»: voz de Carmelo, ambiente de noche, música y efectos.

Uso: python3 tools/audio/escena/faroles.py <carpeta de trabajo>

En la carpeta de trabajo hacen falta:
  voz/<bloque>.mp3   la toma de ElevenLabs de cada bloque
  voz/<bloque>.json  sus palabras con tiempos (`words`) y el inicio y final de
                     la voz de cada párrafo (`starts`, `ends`)
  sonido/amb_noche.mp3, fx_bramido.mp3, fx_aullido.mp3 y musica_larga.wav (la
  música de la leyenda del Potro empalmada consigo misma, como en mezcla.py)
Los identificadores de cada pieza están en el manifiesto de audio de la ruta.

La voz no se recorta ni se reordena: solo se abren silencios donde entra un
efecto, siempre dentro de una pausa que ya tenía la toma. Así los tiempos de
las palabras siguen valiendo, desplazados. Escribe en out/ cada bloque
mezclado y out/cortes.json con los tiempos de la voz ya desplazados (los que
van al manifiesto). Se para si un corte entre párrafos no cae en silencio.
Con KEEP=1 deja también las pistas intermedias (voz, ambiente, premezcla).
"""
import json
import os
import re
import subprocess
import sys

os.chdir(sys.argv[1] if len(sys.argv) > 1 else '.')

LEAD, TAIL = 1.5, 1.8                 # ambiente antes y después de la voz (s)
VOICE, AMB, MUSIC = -19.0, -34.0, -33.0  # niveles buscados (LUFS) antes de normalizar
FX = {'bramido': ('fx_bramido', -27.0), 'aullido': ('fx_aullido', -28.0)}

# Lo que pide cada guion. Una palabra se da como (texto exacto, aparición).
# fx: tras la palabra, abre `gap` segundos y suena el efecto.
PLAN = {
    '00-presentacion': {},
    '01-plaza-de-don-gome': {},
    '02-calle-osario': {
        # 🎵 entra muy baja antes de «De ese caño» y se corta en seco antes de
        # «Y junto al caño encontró al fantasma», con un instante de silencio.
        'music': (('De', 1), ('adelante.', 1)),
        'fx': [(('bramidos.', 1), 'bramido', 2.0),
               (('aquí.', 1), 'aullido', 2.3),      # «oyó un aullido al pasar por aquí»
               (('aullido.', 1), 'aullido', 2.1)],  # «Otra vez el aullido»
        'gaps': [(('adelante.', 1), 0.9)],
    },
    # 🔊 el ambiente se apaga desde «escucha el silencio de la plaza» y se deja
    # un rato la plaza de verdad antes del último párrafo.
    '03-capuchinos-de-noche': {'amb_out': (('escucha', 1), 3.5), 'gaps': [(('plaza.', 1), 2.5)]},
    # 🔊 el ambiente se apaga con la última frase.
    '04-cierre': {'amb_out': (('Y', 2), None)},
}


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
    """Duración real de la toma una vez decodificada (sin el relleno del MP3)."""
    pcm = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 's16le', '-ac', '1',
                          '-ar', '44100', '-'], capture_output=True, check=True).stdout
    return len(pcm) / 2 / 44100


def silences(path, noise='-45dB', d=0.1):
    out = run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af',
               f'silencedetect=n={noise}:d={d}', '-f', 'null', '-']).stderr
    s = [float(x) for x in re.findall(r'silence_start: (-?[0-9.]+)', out)]
    e = [float(x) for x in re.findall(r'silence_end: ([0-9.]+)', out)]
    return list(zip(s, e + [dur(path)] * (len(s) - len(e))))


def mix_block(bid, plan):
    take = f'voz/{bid}.mp3'
    data = json.load(open(f'voz/{bid}.json'))
    words = [w for w in data['words'] if w['type'] == 'word']
    quiet = silences(take)

    def word(ref):
        text, nth = ref
        hits = [i for i, w in enumerate(words) if w['text'] == text]
        return hits[nth - 1]

    def pause_after(ref):
        """Mitad de la pausa de la toma que sigue a la palabra."""
        i = word(ref)
        a = words[i]['end'] - 0.8
        b = words[i + 1]['start'] if i + 1 < len(words) else dur(take)
        best = max(quiet, key=lambda q: min(q[1], b) - max(q[0], a))
        assert min(best[1], b) - max(best[0], a) > 0.1, f'{bid}: sin pausa tras {ref}'
        return (best[0] + best[1]) / 2

    inserts = []                      # (instante en la toma, segundos que se abren)
    effects = []                      # (instante en la toma, efecto)
    for ref, name, gap in plan.get('fx', []):
        t = pause_after(ref)
        inserts.append((t, gap))
        effects.append((t, name))
    for ref, gap in plan.get('gaps', []):
        inserts.append((pause_after(ref), gap))
    inserts.sort()

    def at(t, after_gap=True):
        """Instante de la mezcla que corresponde al instante `t` de la toma."""
        return LEAD + t + sum(g for p, g in inserts if p < t or (after_gap and p == t))

    raw = decoded(take)
    voice_end = at(raw)
    total = voice_end + TAIL

    os.makedirs('out', exist_ok=True)

    def render(inputs, filters, path):
        script = path + '.filter.txt'
        open(script, 'w').write(';\n'.join(filters))
        cmd = ['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error']
        for src in inputs:
            cmd += ['-i', src]
        run(cmd + ['-filter_complex_script', script, '-map', '[out]', '-c:a', 'pcm_s16le', path])
        os.remove(script)
        assert abs(dur(path) - total) < 0.01, f'{path}: {dur(path):.2f} s en vez de {total:.2f}'
        return path

    # Cada pista se prepara aparte y se mezcla al final: en una sola pasada,
    # ffmpeg 6.1 cortaba la mezcla en el primer silencio abierto.
    # Voz: trozos entre los silencios abiertos, empalmados con silencio exacto.
    vg = VOICE - loudness(take)
    cuts = [0.0] + [p for p, _ in inserts] + [raw]
    gaps = [LEAD] + [g for _, g in inserts] + [TAIL]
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
    voice = render([take], filters, f'out/{bid}.voz.wav')

    # Ambiente: en bucle, de principio a fin o hasta donde pida el guion.
    amb = 'sonido/amb_noche.mp3'
    fade_at, fade_len = voice_end, TAIL
    if 'amb_out' in plan:
        ref, length = plan['amb_out']
        fade_at = at(words[word(ref)]['start']) - 0.1
        fade_len = length or total - fade_at
    bed = render([amb], [
        f'[0:a]aformat=sample_rates=44100:channel_layouts=stereo,'
        f'aloop=loop=-1:size={round(decoded(amb) * 44100)},atrim=0:{total:.3f},asetpts=PTS-STARTPTS,'
        f'volume={AMB - loudness(amb):.2f}dB,afade=t=in:d={LEAD},'
        f'afade=t=out:st={fade_at:.3f}:d={fade_len:.3f}[out]'], f'out/{bid}.amb.wav')

    inputs = [voice, bed]
    filters = ['[0:a]asplit=2[voice][sc]']
    beds = ['[1:a]']
    music = None
    if 'music' in plan:
        (r_in, r_out) = plan['music']
        i_in = word(r_in)
        a = at((words[i_in - 1]['end'] + words[i_in]['start']) / 2)
        b = at(pause_after(r_out), after_gap=False)
        music = (round(a, 3), round(b, 3))
        song = 'sonido/musica_larga.wav'
        inputs.append(song)
        filters.append(f'[{len(inputs) - 1}:a]atrim=0:{b - a:.3f},asetpts=PTS-STARTPTS,'
                       f'aformat=sample_rates=44100:channel_layouts=stereo,'
                       f'volume={MUSIC - loudness(song):.2f}dB,afade=t=in:d=2.5,'
                       f'afade=t=out:st={b - a - 0.04:.3f}:d=0.04,adelay={round(a * 1000)}:all=1[mus]')
        beds.append('[mus]')

    filters.append(''.join(beds) + f'amix=inputs={len(beds)}:normalize=0,apad=whole_dur={total:.3f}[beds]')
    filters.append('[beds][sc]sidechaincompress=threshold=0.02:ratio=4:attack=60:release=700[ducked]')

    placed = []
    for k, (t, name) in enumerate(effects):
        path = f'sonido/{FX[name][0]}.mp3'
        start = at(t, after_gap=False) + 0.05
        placed.append(dict(effect=name, at=round(start, 3)))
        inputs.append(path)
        filters.append(f'[{len(inputs) - 1}:a]aformat=sample_rates=44100:channel_layouts=stereo,'
                       f'volume={FX[name][1] - loudness(path):.2f}dB,'
                       f'adelay={round(start * 1000)}:all=1[fx{k}]')
    mixed = ['[voice]', '[ducked]'] + [f'[fx{k}]' for k in range(len(effects))]
    filters.append(''.join(mixed) + f'amix=inputs={len(mixed)}:normalize=0:duration=longest,'
                   f'apad=whole_dur={total:.3f},atrim=0:{total:.3f}[out]')
    pre = render(inputs, filters, f'out/{bid}.wav')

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
    starts = [round(at(s), 3) for s in data['starts']]
    ends = [round(at(e), 3) for e in data['ends']]
    # La app corta cada párrafo a mitad de la pausa entre dos: tiene que caer
    # en silencio de la voz.
    voice_quiet = silences(voice, noise='-40dB', d=0.15)
    for k in range(1, len(starts)):
        x = (ends[k - 1] + starts[k]) / 2
        assert any(a + 0.03 <= x <= b - 0.03 for a, b in voice_quiet), f'{bid}: corte {x:.2f} con voz'
    if not os.environ.get('KEEP'):
        for path in (pre, bed, voice):
            os.remove(path)

    print(f'{bid}: {dur(final):.1f} s, {len(effects)} efectos, música {music}, '
          f'{gain:+.2f} dB, techo {ceiling} dBFS, pico real {tp} dBTP')
    return dict(duration=round(dur(final), 3), starts=starts, ends=ends,
                inserts=[[round(p, 3), g] for p, g in inserts], music=music, effects=placed,
                voice_gain_db=round(vg, 2), final_gain_db=round(gain, 2), limiter_ceiling_dbfs=ceiling)


if __name__ == '__main__':
    result = {bid: mix_block(bid, plan) for bid, plan in PLAN.items()}
    json.dump(result, open('out/cortes.json', 'w'), ensure_ascii=False, indent=1)
