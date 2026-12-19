"""Mezcla la parada «La posada del Potro» con voces, música, ambiente y efectos.

Uso: python3 tools/audio/escena/mezcla.py <carpeta de trabajo>

En la carpeta de trabajo hacen falta plan.json (las piezas en el orden del
guion: `plan.py tabernas/01-posada-del-potro.md > plan.json`), los cortes del
narrador (narrador_cortes.json: copia de potro-narrador-cortes.json, sacados
de los tiempos por palabra de ElevenLabs Scribe) y, en gen/, los audios de
cada pieza, que se descargan del flujo de ElevenLabs (los identificadores
están en el manifiesto de audio de la ruta). Coloca cada
pieza en una línea de tiempo, mezcla con ffmpeg (música y ambiente se apartan
solos cuando hay voz) y escribe:
  mix/01-posada-del-potro.mp3  la parada mezclada
  mix/timeline.json            inicio y fin de la voz de cada párrafo
"""
import json
import os
import re
import subprocess
import sys

os.chdir(sys.argv[1] if len(sys.argv) > 1 else '.')
G = 'gen/'
VOICE_LUFS = -19.0


def loudness(path, start=None, end=None):
    cmd = ['ffmpeg', '-hide_banner', '-nostats']
    if start is not None:
        cmd += ['-ss', str(start), '-to', str(end)]
    cmd += ['-i', path, '-af', 'ebur128', '-f', 'null', '-']
    out = subprocess.run(cmd, capture_output=True, text=True).stderr
    return float(re.findall(r'I:\s+(-?[0-9.]+) LUFS', out)[-1])


def dur(path):
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                                 '-of', 'csv=p=0', path], capture_output=True, text=True).stdout)


items = json.load(open('plan.json'))
cuts = json.load(open('narrador_cortes.json'))
narr_gain = VOICE_LUFS - loudness(G + 'narrador.mp3')

# Archivo de cada personaje, en orden de aparición.
files = {'Mesonero': ['mesonero1', 'mesonero2', 'mesonero3', 'mesonero4'],
         'Capitán': ['capitan1', 'capitan2', 'capitan3'],
         'Muchacha': ['muchacha1', 'muchacha2']}
targets = {'Mesonero': VOICE_LUFS, 'Capitán': VOICE_LUFS, 'Muchacha': VOICE_LUFS - 2}

# Efectos: archivo, nivel buscado (LUFS) y cuánto deja pasar antes de la
# siguiente pieza (s; negativo = la voz entra antes de que acabe el efecto).
effects = {
    'tres golpes': ('fx_golpes', -21, None),
    'la puerta se abre': ('fx_puerta_caballo', -25, 4.2),
    'pasos que suben': ('fx_escalera', -26, 3.8),
    'una puerta que cruje': ('fx_puerta_cruje', -25, None),
    'las contraventanas': ('fx_contraventanas', -22, None),
    'un trueno': ('fx_trueno', -21, 2.2),
    'un tajo de espada': ('fx_tajo', -24, None),
    'las puertas pesadas': ('fx_portones_caballo', -25, 6.0),
}

speech, sfx, beds = [], [], []   # piezas colocadas
t = 2.0                           # la música entra sola dos segundos
music_on = [(0.0, None)]          # tramos de música (inicio, fin)
ambient = []                      # (archivo, inicio, fin, nivel)
storm_start = dawn_start = None
narr_i = 0
counters = {k: 0 for k in files}
gap_after_speech = 0.55
pending_gap = 0.0

for it in items:
    kind = it['type']
    if kind == 'segment':
        continue
    if kind == 'speech':
        spk = it['speaker']
        if spk == 'Narrador':
            s, e = cuts['starts'][narr_i], cuts['ends'][narr_i]
            src_start = max(0.0, s - 0.06)
            src_end = e + 0.25
            if narr_i + 1 < len(cuts['starts']):
                src_end = min(src_end, (e + cuts['starts'][narr_i + 1]) / 2)
            narr_i += 1
            entry = dict(src=G + 'narrador.mp3', ss=src_start, to=src_end, gain=narr_gain,
                         reverb=False, speech_offset=s - src_start, speech_len=e - s)
        else:
            name = files[spk][counters[spk]]
            counters[spk] += 1
            path = G + name + '.mp3'
            d = dur(path)
            entry = dict(src=path, ss=0.0, to=d, gain=targets[spk] - loudness(path),
                         reverb=True, speech_offset=0.0, speech_len=d - 0.05)
        t += pending_gap
        entry['at'] = t
        entry['speaker'] = spk
        speech.append(entry)
        t += entry['to'] - entry['ss']
        # Entre réplicas de un diálogo, menos aire que entre párrafos.
        pending_gap = 0.35 if spk != 'Narrador' else gap_after_speech
        continue

    text = it['text']
    if kind == 'música':
        if text.startswith('se corta'):
            # Se corta con el golpe de las contraventanas.
            music_on[-1] = (music_on[-1][0], sfx[-1]['at'] + 0.8)
        elif text.startswith('vuelve'):
            music_on.append((t + 0.5, None))
        elif text.startswith('se apaga'):
            music_on[-1] = (music_on[-1][0], t + 2.5)
            pending_gap = 2.5
        continue
    if kind == 'ambiente':
        if text.startswith('noche de tormenta'):
            storm_start = t + pending_gap
            pending_gap += 2.2
        elif text.startswith('amanece'):
            ambient.append(('amb_tormenta', storm_start, t + pending_gap + 2.0, -31))
            dawn_start = t + pending_gap
            pending_gap += 2.8
        continue
    if kind == 'efecto':
        key = next(k for k in effects if text.startswith(k))
        name, level, overlap = effects[key]
        path = G + name + '.mp3'
        d = dur(path)
        at = t + min(pending_gap, 0.35)
        sfx.append(dict(src=path, at=at, gain=level - loudness(path)))
        if key == 'un tajo de espada':
            # El salto al corral, justo detrás del tajo.
            p2 = G + 'fx_salto.mp3'
            sfx.append(dict(src=p2, at=at + 0.85, gain=-24 - loudness(p2)))
            d = 0.85 + dur(p2)
        t = at + (overlap if overlap is not None else d)
        pending_gap = 0.35
        continue

end = t + 1.5
ambient.append(('amb_amanecer', dawn_start, None, -33))
# El amanecer se retira cuando vuelve la música.
ambient[-1] = ('amb_amanecer', dawn_start, music_on[-1][0] + 4.0, -33)
music_on[-1] = (music_on[-1][0], music_on[-1][1] or end)

# --- ffmpeg ---------------------------------------------------------------
inputs, filters, voice_labels, sfx_labels, bed_labels = [], [], [], [], []


def add_input(path, loop=False):
    if loop:
        inputs.extend(['-stream_loop', '-1'])
    inputs.extend(['-i', path])
    return len([x for x in inputs if x == '-i']) - 1


room = 'aecho=1.0:0.95:35|61:0.14|0.07'
for k, s in enumerate(speech):
    i = add_input(s['src'])
    chain = (f"[{i}:a]atrim={s['ss']:.3f}:{s['to']:.3f},asetpts=PTS-STARTPTS,"
             f"aformat=sample_rates=44100:channel_layouts=mono,volume={s['gain']:.2f}dB,"
             f"afade=t=in:d=0.02,afade=t=out:st={s['to'] - s['ss'] - 0.06:.3f}:d=0.06")
    if s['reverb']:
        chain += ',' + room
    chain += f",adelay={int(s['at'] * 1000)}:all=1[v{k}]"
    filters.append(chain)
    voice_labels.append(f'[v{k}]')

for k, s in enumerate(sfx):
    i = add_input(s['src'])
    filters.append(f"[{i}:a]aformat=sample_rates=44100:channel_layouts=stereo,"
                   f"volume={s['gain']:.2f}dB,adelay={int(s['at'] * 1000)}:all=1[x{k}]")
    sfx_labels.append(f'[x{k}]')

# Música: el tema de 60 s, empalmado consigo mismo con fundido para el tramo largo.
LONG = G + 'musica_larga.wav'
if not os.path.exists(LONG):
    subprocess.run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', G + 'musica.mp3',
                    '-i', G + 'musica.mp3', '-i', G + 'musica.mp3', '-filter_complex',
                    '[0][1]acrossfade=d=8[ab];[ab][2]acrossfade=d=8', LONG], check=True)
music_gain = -30 - loudness(G + 'musica.mp3')
for k, (a, b) in enumerate(music_on):
    i = add_input(LONG)
    length = b - a
    offset = 0 if k == 0 else 25
    fade_in = 2.5 if k == 0 else 3.0
    fade_out = 0.4 if k == 0 else 2.5
    filters.append(f"[{i}:a]atrim={offset}:{offset + length:.3f},asetpts=PTS-STARTPTS,"
                   f"aformat=sample_rates=44100:channel_layouts=stereo,volume={music_gain:.2f}dB,"
                   f"afade=t=in:d={fade_in},afade=t=out:st={length - fade_out:.3f}:d={fade_out},"
                   f"adelay={int(a * 1000)}:all=1[m{k}]")
    bed_labels.append(f'[m{k}]')

for k, (name, a, b, level) in enumerate(ambient):
    path = G + name + '.mp3'
    i = add_input(path, loop=True)
    length = b - a
    g = level - loudness(path)
    filters.append(f"[{i}:a]atrim=0:{length:.3f},asetpts=PTS-STARTPTS,"
                   f"aformat=sample_rates=44100:channel_layouts=stereo,volume={g:.2f}dB,"
                   f"afade=t=in:d=2.5,afade=t=out:st={length - 3:.3f}:d=3,"
                   f"adelay={int(a * 1000)}:all=1[a{k}]")
    bed_labels.append(f'[a{k}]')

n = len
filters.append(f"{''.join(voice_labels)}amix=inputs={n(voice_labels)}:normalize=0:duration=longest,"
               f"apad=whole_dur={end:.3f},asplit=2[voice][sc]")
filters.append(f"{''.join(bed_labels)}amix=inputs={n(bed_labels)}:normalize=0:duration=longest,"
               f"apad=whole_dur={end:.3f}[beds]")
filters.append(f"{''.join(sfx_labels)}amix=inputs={n(sfx_labels)}:normalize=0:duration=longest,"
               f"apad=whole_dur={end:.3f}[fx]")
filters.append("[sc]aformat=channel_layouts=stereo[sc2]")
filters.append("[beds][sc2]sidechaincompress=threshold=0.02:ratio=4:attack=60:release=700:makeup=1[ducked]")
filters.append("[voice]aformat=channel_layouts=stereo[voice2]")
STEM = os.environ.get('STEM')  # voice / bg: pistas sin normalizar, para medir
if STEM == 'voice':
    filters.append(f"[voice2]atrim=0:{end:.3f}[out]; [ducked][fx]amix=inputs=2,anullsink")
elif STEM == 'bg':
    filters.append(f"[ducked][fx]amix=inputs=2:normalize=0:duration=longest,atrim=0:{end:.3f}[out]; [voice2]anullsink")
else:
    filters.append(f"[voice2][ducked][fx]amix=inputs=3:normalize=0:duration=longest,atrim=0:{end:.3f}[out]")

os.makedirs('mix', exist_ok=True)
with open('mix/filter.txt', 'w') as f:
    f.write(';\n'.join(filters))
final = os.environ.get('OUT', 'mix/01-posada-del-potro.mp3')
pre = final if STEM else 'mix/premezcla.wav'
cmd = ['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error'] + inputs + [
    '-filter_complex_script', 'mix/filter.txt', '-map', '[out]', '-c:a', 'pcm_s16le', pre]
subprocess.run(cmd, check=True)
if not STEM:
    # Normalización en dos pasadas (lineal): -16 LUFS, pico real -1.5 dBTP.
    target = 'I=-16:TP=-1.5:LRA=11'
    err = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', pre, '-af',
                          f'loudnorm={target}:print_format=json', '-f', 'null', '-'],
                         capture_output=True, text=True).stderr
    m = json.loads(err[err.rindex('{'):err.rindex('}') + 1])
    af = (f"loudnorm={target}:linear=true:measured_I={m['input_i']}:measured_TP={m['input_tp']}:"
          f"measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']},"
          "aresample=44100")
    subprocess.run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', pre, '-af', af,
                    '-c:a', 'libmp3lame', '-b:a', '160k', '-ar', '44100', final], check=True)
    os.remove(pre)

timeline = [dict(speaker=s['speaker'], start=round(s['at'] + s['speech_offset'], 3),
                 end=round(s['at'] + s['speech_offset'] + s['speech_len'], 3)) for s in speech]
json.dump(dict(duration=round(end, 3), paragraphs=timeline,
               music=music_on, ambient=[a[:3] for a in ambient],
               effects=[dict(src=s['src'], at=round(s['at'], 3)) for s in sfx]),
          open('mix/timeline.json', 'w'), ensure_ascii=False, indent=1)
print(f'{len(speech)} párrafos, {len(sfx)} efectos, {end:.1f} s')
