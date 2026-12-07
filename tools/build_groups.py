#!/usr/bin/env python3
"""Склеивает части одной пьесы в «целое»: songs/full_<группа>.json, а в songs/index.json
у каждой части появляется поле full {id,title,n,duration,...}. Запускать после build_songs.py."""
import json, os, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAP = 2.5
# группа: (название целого, [id частей по порядку])
G = {
 'moonlight': ('Лунная соната целиком', ['moonlight1', 'moonlight2', 'pm_moon3']),
 'wanderer': ('Фантазия «Скиталец» целиком', ['pm_wand1', 'pm_wand2', 'pm_wand3', 'pm_wand4']),
 'pathetique': ('Патетическая соната целиком', ['pathetique1', 'pathetique2', 'pathetique3']),
 'b_son19': ('Соната № 19 целиком', ['b_son19_1', 'b_son19_2']),
 'b_son20': ('Соната № 20 целиком', ['b_son20_1', 'b_son20_2']),
 'b_son25': ('Соната № 25 «Кукушка» целиком', ['b_son25_1', 'b_son25_2', 'b_son25_3']),
 'b_son1': ('Соната № 1 целиком', ['b_son1_1', 'b_son1_2', 'b_son1_3', 'b_son1_4']),
 'b_son6': ('Соната № 6 целиком', ['b_son6_1', 'b_son6_2', 'b_son6_3']),
 'b_son5': ('Соната № 5, части I и III', ['b_son5_1', 'b_son5_3']),
 'b_son24': ('Соната № 24 «Тереза» целиком', ['b_son24_1', 'b_son24_2']),
 'appass': ('Аппассионата, части II–III', ['appassionata2', 'pm_appass3']),
 'tempest': ('Соната № 17 «Буря», части I–II', ['tempest1', 'tempest2']),
 'k545': ('Соната K. 545 целиком', ['k545', 'k545_2', 'k545_3']),
 'cl_36_1': ('Сонатина op. 36 № 1 целиком', ['cl_36_1_1', 'cl_36_1_2', 'cl_36_1_3']),
 'nachtmusik': ('Маленькая ночная серенада, части I и IV', ['nachtmusik1', 'nachtmusik4']),
}
def main():
    idx = json.load(open(os.path.join(ROOT, 'songs', 'index.json'), encoding='utf-8'))
    by = {s['id']: s for s in idx}
    for it in idx: it.pop('full', None)
    for g, (title, parts) in G.items():
        parts = [p for p in parts if p in by]
        if len(parts) < 2: continue
        out = {'id': 'full_' + g, 'title': title, 'composer': by[parts[0]]['composer'], 'music': [], 'easy': [], 'hard': [], 'virt': [], 'raw': {}}
        off = 0.0; dur_sum = 0.0; prevend = 0.0
        for k, p in enumerate(parts):
            d = json.load(open(os.path.join(ROOT, 'songs', p + '.json'), encoding='utf-8'))
            shift = 0.0 if k == 0 else off + GAP - 3.0   # у каждой части свой разгон LEAD=3 с — вырезаем
            for key in ('music', 'easy', 'hard', 'virt'):
                for n in d[key]:
                    m = list(n); m[0] = round(m[0] + shift, 3); out[key].append(m)
            off = d['duration'] + shift
            for m, v in d.get('raw', {}).items():
                out['raw'][m] = max(out['raw'].get(m, 0), v)
        out['duration'] = round(off, 1)
        json.dump(out, open(os.path.join(ROOT, 'songs', 'full_' + g + '.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
        lv = {m: max(by[p]['level'][m] for p in parts) for m in ('easy', 'hard', 'virt')}
        f = {'id': out['id'], 'title': title, 'n': len(parts), 'duration': out['duration'], 'level': lv,
             'easy': len(out['easy']), 'hard': len(out['hard']), 'virt': len(out['virt'])}
        for p in parts: by[p]['full'] = f
        print(g, len(parts), out['duration'])
    json.dump(idx, open(os.path.join(ROOT, 'songs', 'index.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
if __name__ == '__main__': main()
