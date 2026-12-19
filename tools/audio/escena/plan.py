"""Convierte una parada con guion sonoro en una lista ordenada de piezas.

Uso: python3 tools/audio/escena/plan.py <guion.md> > plan.json
"""
import json, re, sys
md = open(sys.argv[1], encoding='utf-8').read()
body = md.split('## Guion', 1)[1].split('## Observación', 1)[0]
items = []
para = []
def flush():
    if para:
        text = ' '.join(para).strip()
        m = re.match(r'^\*\*([^*:]+):\*\*\s*(.*)$', text)
        spk, t = (m.group(1), m.group(2)) if m else ('Narrador', text)
        items.append({'type': 'speech', 'speaker': spk, 'text': t})
        para.clear()
for line in body.splitlines():
    if line.startswith('>'):
        t = line[1:].strip()
        if t == '':
            flush()
        else:
            para.append(t)
        continue
    flush()
    m = re.match(r'^(🎵|🔊) \*\*(Música|Ambiente|Efecto):\*\* (.*)$', line)
    if m:
        items.append({'type': m.group(2).lower(), 'text': m.group(3)})
    elif line.startswith('### '):
        items.append({'type': 'segment', 'text': line[4:]})
flush()
json.dump(items, sys.stdout, ensure_ascii=False, indent=1)
