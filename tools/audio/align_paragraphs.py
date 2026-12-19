"""Cortes entre párrafos de las grabaciones de una ruta.

ElevenLabs no siempre devuelve el momento de cada palabra. Sin él, este
script busca dónde empieza cada párrafo:

1. Lee el mismo texto con una voz sintética local (espeak-ng con la voz
   femenina MBROLA es3), frase a frase, sabiendo dónde empieza cada una.
2. Alinea la grabación con esa lectura (DTW sobre MFCC).
3. Ajusta cada inicio de párrafo a la pausa larga (≥ 0,4 s) más cercana.

Con --check lo prueba en los bloques que sí tienen tiempos de ElevenLabs y
muestra el error. El 5 de diciembre de 2026 acertó los 5 cortes de control con
un error máximo de 0,06 s.

Requisitos (gratuitos, solo para desarrollo): ffmpeg, espeak-ng, mbrola-es3 y
numpy.

Uso, desde la raíz del repositorio:
  cd app && BLOCKS_OUT=/tmp/blocks.json flutter test test/export_blocks_test.dart
  python3 tools/audio/align_paragraphs.py /tmp/blocks.json \
      content/cities/cordoba/pilot-r1/audio [--check]
"""
import json
import os
import re
import subprocess
import sys
import tempfile

import numpy as np

SR, WIN, HOP, NFFT = 16000, 800, 640, 1024
STEP = HOP / SR
VOICE, RATE = 'mb-es3', '170'
MIN_PAUSE = 0.4
MAX_SHIFT = 1.2


def load(path):
    raw = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768


def silences(path):
    out = subprocess.run(
        ['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af',
         'silencedetect=noise=-35dB:d=0.15', '-f', 'null', '-'],
        capture_output=True, text=True).stderr
    starts = [float(x) for x in re.findall(r'silence_start: ([0-9.]+)', out)]
    ends = [float(x) for x in re.findall(r'silence_end: ([0-9.]+)', out)]
    return list(zip(starts, ends))


def duration(path):
    return float(subprocess.run(
        ['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path],
        capture_output=True, text=True, check=True).stdout)


def _mel_bank(n=40, fmin=80, fmax=7600):
    def hz2mel(f): return 2595 * np.log10(1 + f / 700)
    def mel2hz(m): return 700 * (10 ** (m / 2595) - 1)
    pts = mel2hz(np.linspace(hz2mel(fmin), hz2mel(fmax), n + 2))
    bins = np.floor((NFFT + 1) * pts / SR).astype(int)
    bank = np.zeros((n, NFFT // 2 + 1), np.float32)
    for i in range(1, n + 1):
        lo, mid, hi = bins[i - 1], bins[i], bins[i + 1]
        bank[i - 1, lo:mid] = (np.arange(lo, mid) - lo) / max(mid - lo, 1)
        bank[i - 1, mid:hi] = (hi - np.arange(mid, hi)) / max(hi - mid, 1)
    return bank


BANK = _mel_bank()
DCT = np.cos(np.pi / 40 * (np.arange(40)[None, :] + 0.5) * np.arange(14)[:, None]).astype(np.float32)


def mfcc(x):
    x = np.append(x[0], x[1:] - 0.97 * x[:-1])
    n = 1 + max(0, (len(x) - WIN) // HOP)
    frames = x[np.arange(WIN)[None, :] + HOP * np.arange(n)[:, None]] * np.hamming(WIN).astype(np.float32)
    power = np.abs(np.fft.rfft(frames, NFFT)) ** 2
    c = (np.log(power @ BANK.T + 1e-10) @ DCT.T)[:, 1:]
    return (c - c.mean(0)) / (c.std(0) + 1e-6)


SENTENCE_END = re.compile(r'[.?!…:;](?:[»”"\)])*(?=\s|$)')


def sentences(paragraph):
    out, prev = [], 0
    for m in SENTENCE_END.finditer(paragraph):
        out.append(paragraph[prev:m.end()].strip())
        prev = m.end()
    if paragraph[prev:].strip():
        out.append(paragraph[prev:].strip())
    return out


def synthesize(paragraphs):
    """Lectura sintética y, por párrafo, el segundo en que empieza."""
    pieces, starts, t = [], [], 0.0
    gap = np.zeros(int(0.25 * SR), np.float32)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, 's.wav')
        for p in paragraphs:
            starts.append(t)
            for s in sentences(p):
                subprocess.run(['espeak-ng', '-v', VOICE, '-s', RATE, '-w', wav, s],
                               check=True, stderr=subprocess.DEVNULL)
                a = load(wav)
                voiced = np.nonzero(np.abs(a) > 0.01)[0]
                if len(voiced):
                    a = a[voiced[0]:voiced[-1] + 1]
                pieces += [a, gap]
                t += (len(a) + len(gap)) / SR
    return np.concatenate(pieces), starts


def first_frames(real, synth):
    """DTW: por cada trama de la grabación, la lectura sintética avanza 0-3
    tramas. Devuelve, por trama sintética, la primera trama de la grabación
    alineada con ella."""
    n, m = len(real), len(synth)
    cost = (real ** 2).sum(1)[:, None] + (synth ** 2).sum(1)[None, :] - 2 * real @ synth.T
    cost = np.sqrt(np.maximum(cost, 0)).astype(np.float32)
    inf = np.float32(1e30)
    acc = np.full(m, inf, np.float32)
    acc[0] = cost[0, 0]
    back = np.zeros((n, m), np.int8)
    cols = np.arange(m)
    for i in range(1, n):
        options = np.stack([acc, np.r_[inf, acc[:-1]], np.r_[[inf] * 2, acc[:-2]], np.r_[[inf] * 3, acc[:-3]]])
        k = options.argmin(0)
        back[i] = k
        acc = cost[i] + options[k, cols]
    first = np.zeros(m, int)
    j = m - 1
    for i in range(n - 1, 0, -1):
        first[j] = i
        j -= int(back[i, j])
        if j <= 0:
            break
    for jj in range(1, m):
        if first[jj] == 0:
            first[jj] = first[jj - 1]
    return first


def cut(paragraphs, mp3):
    """Inicios y finales de la voz de cada párrafo, en segundos."""
    synth, synth_starts = synthesize(paragraphs)
    first = first_frames(mfcc(load(mp3)), mfcc(synth))
    def to_real(t): return first[min(int(t / STEP), len(first) - 1)] * STEP
    total = duration(mp3)
    sil = silences(mp3)
    lead = sil[0][1] if sil and sil[0][0] < 0.05 else 0.0
    trail = sil[-1][0] if sil and sil[-1][1] > total - 0.05 else total
    pauses = [s for s in sil if s[1] - s[0] >= 0.3 and s[0] > lead and s[1] < trail]
    starts, ends, warnings = [lead], [], []
    for k in range(1, len(paragraphs)):
        estimate = to_real(synth_starts[k])
        near = [s for s in pauses if s[1] - s[0] >= MIN_PAUSE and abs(s[1] - estimate) <= MAX_SHIFT]
        a, b = min(near or pauses, key=lambda s: abs(s[1] - estimate))
        if len(near) != 1:
            warnings.append(f'párrafo {k + 1}: {len(near)} pausas largas cerca; '
                            f'elegida a {b - estimate:+.2f} s de lo estimado')
        ends.append(a)
        starts.append(b)
    ends.append(trail)
    return [round(x, 3) for x in starts], [round(x, 3) for x in ends], warnings


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    check = '--check' in sys.argv
    blocks = json.load(open(args[0]))
    audio = args[1]
    path = os.path.join(audio, 'manifest.json')
    manifest = json.load(open(path))
    changed = False
    for b in manifest['blocks']:
        mp3 = os.path.join(audio, b['file'])
        known = b.get('starts') is not None
        if not os.path.exists(mp3) or known != check:
            continue
        starts, ends, warnings = cut(blocks[b['id']], mp3)
        if check:
            errors = [round(s - t, 3) for s, t in zip(starts, b['starts'])]
            print(f"{b['id']}: error de cada inicio (s) {errors}")
        else:
            b['starts'], b['ends'] = starts, ends
            b['timing'] = 'alineación (tools/audio/align_paragraphs.py)'
            changed = True
            print(f"{b['id']}: {starts}")
        for w in warnings:
            print(f'  aviso, {w}')
    if changed:
        text = json.dumps(manifest, ensure_ascii=False, indent=1)
        text = re.sub(r'\[\s*([0-9.,\s]+?)\s*\]',
                      lambda m: '[' + ', '.join(x.strip() for x in m.group(1).split(',')) + ']', text)
        open(path, 'w').write(text + '\n')


if __name__ == '__main__':
    main()
