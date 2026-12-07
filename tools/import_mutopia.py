"""Копирует MIDI из загрузки Mutopia в midi/ и дописывает songs/catalog.json по списку tools/new_1_6.py.
Запуск: python3 tools/import_mutopia.py /tmp/mut"""
import json, os, re, shutil, sys
sys.path.insert(0, os.path.dirname(__file__))
import new_1_6 as N
from build_songs import read_notes

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1]
LIC = {'publicdomain': 'Public Domain', 'cca': 'CC BY', 'ccasa': 'CC BY-SA'}
meta = {x['id']: x for x in json.load(open(os.path.join(SRC, 'full.json')))}
cat_path = os.path.join(ROOT, 'songs', 'catalog.json')
cat = json.load(open(cat_path, encoding='utf-8'))
have = {s['id'] for s in cat}
for s in cat:
    if s['id'] in N.PIANISTA_OLD:
        s['pianista'] = True
added = 0
for row in N.ROWS.strip().split('\n'):
    f, sid, title, ck, opts, pian = row.split('|')
    if sid in have:
        continue
    mid = re.match(r'(?:mid|ens)/(\d+)', f).group(1)
    m = meta[mid]
    dst = sid + '.mid'
    shutil.copy(os.path.join(SRC, f), os.path.join(ROOT, 'midi', dst))
    comp, country, years = N.COMPOSERS[ck]
    e = dict(id=sid, file=dst, title=title, composer=comp, country=country, years=years, factor=1.0)
    o = dict(kv.split('=') for kv in opts.split(';') if kv)
    tracks, _ = read_notes(os.path.join(ROOT, 'midi', dst), 1.0)
    ne = [i for i, t in enumerate(tracks) if t]
    avg = {i: sum(n[2] for n in tracks[i]) / len(tracks[i]) for i in ne}
    if o.get('melody') == 'all':
        e['melody'] = ne; e['bass'] = None; e['split'] = int(o.get('split', 60))
    elif 'melody' in o:
        e['melody'] = int(o['melody'])
        e['bass'] = int(o['bass']) if 'bass' in o else None
        if 'split' in o: e['split'] = int(o['split'])
    elif len(ne) == 1:
        e['melody'] = ne[0]; e['bass'] = None; e['split'] = 60
    else:
        top = max(ne, key=lambda i: avg[i])
        e['melody'] = top; e['bass'] = [i for i in ne if i != top]
    if pian == 'p':
        e['pianista'] = True
    ftp = m['ftp'][0] if m.get('ftp') else 'https://www.mutopiaproject.org'
    e['license'] = LIC.get(m['licid'], m['licid'])
    e['source'] = 'Mutopia Project, %s, %s' % (ftp, e['license'])
    cat.append(e); have.add(sid); added += 1
json.dump(cat, open(cat_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('добавлено', added, 'всего', len(cat))
