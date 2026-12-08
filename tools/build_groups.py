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
# Папки со сборниками и сонатами, чьи части лежат в каталоге отдельными пьесами (без склейки «целиком»).
# папка: (название, регулярное выражение по id)
import re
COLL = {
 'c_inv': ('Двухголосные инвенции', r'bach_inv\d+$'), 'c_wtc1': ('Хорошо темперированный клавир, том I', r'bach_wtc|bachc$|bach_wtc'),
 'c_bach_anh': ('Нотная тетрадь Анны Магдалены Бах', r'bach_(anh|pol|march)'), 'c_fr5': ('Французская сюита № 5', r'bach_fr5'),
 'c_ch_pr': ('24 прелюдии, op. 28', r'(ch_pr\d+|pm_chpn_p\d+)$'), 'c_ch_noct': ('Ноктюрны', r'ch_noct|nocturne92|pm_chpn_op27_1'),
 'c_ch_et': ('Этюды', r'ch_et|ch_nouv|pm_chpn_op25'), 'c_ch_maz': ('Мазурки', r'ch_maz|pm_chpn_op7|pm_chpn_op33'),
 'c_sch_alb': ('Альбом для юношества, op. 68', r'sch_alb|pm_scn68'), 'c_sch_kind': ('Детские сцены, op. 15', r'sch_kind|pm_scn15'),
 'c_mu': ('Картинки с выставки', r'mu_'), 'c_tch_seasons': ('Времена года, op. 37a', r'tch_(jan|feb|aug)$|pm_ty_(mai|juni|juli|september|oktober|november|maerz|april)$|pm_ty_dec'),
 'c_sb_impr': ('Экспромты, op. 90', r'sb_impr'), 'c_ra_prel': ('Прелюдии, op. 23', r'ra_23_|pm_rac_op23'), 'c_scr': ('Прелюдии Скрябина', r'scr_(11|59|16)'),
 'c_bu': ('Бургмюллер: пьесы', r'bu_|pm_burg_|burgarabesque'), 'c_jo': ('Регтаймы Скотта Джоплина', r'jo_|entertainer|maple'), 'c_sat': ('Сати', r'gymno|gnossienne|sat_'),
 'c_so': ('Марши Соузы', r'so_'), 'c_cz': ('Мелодические этюды, op. 840', r'cz_840'), 'c_ha': ('Сюиты и пьесы Генделя', r'ha_'), 'c_sc': ('Сонаты Скарлатти', r'sc_'),
 'c_vi': ('Времена года Вивальди', r'vi_'), 'c_k331': ('Соната K. 331: тема и вариации', r'k331_'), 'c_du': ('Лёгкие сонаты, op. 46', r'du_46'), 'c_ku': ('Сонатина op. 20 № 1', r'ku_20'),
 'c_me_sww': ('Песни без слов', r'me_|pm_mendel'), 'c_gr': ('Лирические пьесы Грига', r'gr_|pm_grieg'), 'c_li_cons': ('Утешения', r'consolation3|li_cons'),
 'c_ri': ('Римский-Корсаков: пьесы', r'ri_'), 'c_sw': ('Шведские народные танцы', r'sw_folk'), 'c_ra_p': ('Рамо', r'ra_(sauv|plain|tamb)'),
}
def apply_groups(idx):
    for it in idx:
        if 'group' in it: continue
        for g, (t, rx) in COLL.items():
            if re.match(rx, it['id']):
                it['group'] = g; it['groupTitle'] = t; it['part'] = 0; break
    # сонаты из G тоже становятся папками
    for g, (title, parts) in G.items():
        for k, p in enumerate(parts, 1):
            for it in idx:
                if it['id'] == p: it['group'] = g if 'group' not in it or it['group'].startswith('c_') else it['group']; it['groupTitle'] = title.replace(' целиком', ''); it['part'] = k

def main():
    idx = json.load(open(os.path.join(ROOT, 'songs', 'index.json'), encoding='utf-8'))
    by = {s['id']: s for s in idx}
    # автоматические «целиком» для новых многочастных пьес (fullable в каталоге)
    cat = json.load(open(os.path.join(ROOT, 'songs', 'catalog.json'), encoding='utf-8'))
    auto = {}
    for c in cat:
        if c.get('fullable') and c.get('group'): auto.setdefault(c['group'], (c['groupTitle'], []))[1].append((c.get('part', 0), c['id']))
    for g, (t, lst) in auto.items():
        if g not in G: G[g] = (t + ' целиком', [i for _, i in sorted(lst)])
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
    apply_groups(idx)
    json.dump(idx, open(os.path.join(ROOT, 'songs', 'index.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
if __name__ == '__main__': main()
