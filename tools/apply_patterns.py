#!/usr/bin/env python3
"""Применение выученного рисунка Pianista (pattern_model.json) к остальным произведениям Аллегро (не Pianista).
Тайминги и контур мелодии остаются от самой музыки; меняется то, как рисунок ложится на сетку:
  1. шаги мелодии по позициям берутся из выученных вероятностей (пауза × предыдущий шаг) с привязкой к высоте звука;
  2. аккорды — доля и расстояние между нотами как в Pianista;
  3. удержания — доля по паузе до следующей ноты и длина как в Pianista;
  4. глиссандо — пробеги шагом 1–2 позиции с долей как в Pianista.
Запуск: apply_patterns.py [--dry] [id ...]   (без id — все произведения без "pianista": true в songs/index.json)"""
import json, math, os, random, sys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import learn_patterns as L

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL = os.path.join(ROOT, "godot", "pattern_model.json")
KEY_MODE = {"easy": "light", "hard": "normal", "virt": "tech"}

def pick(rng, table, weight=None):
    ws = [(v * (weight(k) if weight else 1.0)) for k, v in table]
    tot = sum(ws)
    if tot <= 0:
        return table[0][0]
    r = rng.random() * tot
    for (k, _), w in zip(table, ws):
        r -= w
        if r <= 0:
            return k
    return table[-1][0][0] if isinstance(table[-1][0], list) else table[-1][0]

def clamp(p):
    return max(0, min(10, int(p)))

def restyle(chart, M, rng):
    gs = [[list(n) for n in g] for g in L.groups_of([list(c) for c in chart])]
    if not gs:
        return []
    ng_ = len(gs)
    gaps = [(gs[i][0][0] - gs[i - 1][0][0]) if i else 1.0 for i in range(ng_)]
    nexts = [(gs[i + 1][0][0] - gs[i][0][0]) if i + 1 < ng_ else 2.0 for i in range(ng_)]
    gcs = [L.gap_class(g) for g in gaps]
    hcs = [L.gap_class(g, L.HOLD_EDGES) for g in nexts]
    is_slide = [any(n[2] == 2 for n in g) for g in gs]

    # --- 1. аккорды: прореживание и расстояние
    own = {}
    for i, g in enumerate(gs):
        core = [n for n in g if n[2] != 2]
        if core:
            a = own.setdefault(gcs[i], [0, 0]); a[1] += 1; a[0] += len(core) > 1
    for i, g in enumerate(gs):
        core = [n for n in g if n[2] != 2]
        if len(core) < 2:
            continue
        cur = own[gcs[i]][0] / max(1, own[gcs[i]][1])
        target = M["chord_p"].get(str(gcs[i]), cur)
        if rng.random() > min(1.0, target / max(cur, 1e-6)):
            mel = max(core, key=lambda n: n[1])
            keep = [n for n in core if n is mel or n[2] == 1]
            gs[i] = keep + [n for n in g if n[2] == 2]
        else:
            mel = max(core, key=lambda n: n[1])
            for n in core:
                if n is mel or n[2] == 1:
                    continue
                iv = int(pick(rng, M["chord_iv"], lambda k: 1.0 if int(k) >= 2 else 0.0)) if M["chord_iv"] else 3
                below = n[1] <= mel[1]
                n[1] = clamp(mel[1] - iv if below else mel[1] + iv)
                if n[1] == mel[1]:
                    n[1] = clamp(mel[1] + (2 if mel[1] < 8 else -2))
    # --- 2. шаги мелодии
    prev_new = None; prevd = None; prev_orig = None
    for i, g in enumerate(gs):
        if is_slide[i] or not g:
            continue
        core = [n for n in g if n[2] != 2]
        if not core:
            continue
        mo = max(n[1] for n in core)
        if prev_new is None:
            newm = mo
        else:
            tbl = M["delta"].get("%d|%s" % (gcs[i], L.dbucket(prevd))) or M["delta"].get("%d|s" % gcs[i])
            if not tbl:
                newm = mo
            else:
                od = mo - (prev_orig if prev_orig is not None else mo)
                def w(d, cur=prev_new, mo=mo, od=od):
                    np_ = cur + d
                    if np_ < 0 or np_ > 10:
                        return 0.0
                    agree = 1.7 if (d > 0) == (od > 0) and (d != 0) == (od != 0) else (0.9 if d == 0 and od == 0 else 0.45)
                    return agree * math.exp(-abs(np_ - mo) / 3.2)
                d = pick(rng, tbl, w)
                newm = clamp(prev_new + int(d))
                if (prev_new + int(d)) != newm:
                    newm = mo
        shift = newm - mo
        for n in g:
            if n[2] != 2:
                n[1] = clamp(n[1] + shift)
        prevd = newm - prev_new if prev_new is not None else None
        prev_new = newm; prev_orig = mo
    # одновременные ноты не на одной позиции
    for g in gs:
        seen = set()
        for n in sorted(g, key=lambda n: -n[1]):
            if n[1] in seen:
                free = [q for q in range(11) if q not in seen]
                if free:
                    n[1] = min(free, key=lambda q: abs(q - n[1]))
            seen.add(n[1])
    # --- 3. удержания
    cnt = {}
    for i, g in enumerate(gs):
        core = [n for n in g if n[2] != 2]
        if core:
            a = cnt.setdefault(hcs[i], [0, 0]); a[1] += 1; a[0] += any(n[2] == 1 for n in core)
    for i, g in enumerate(gs):
        core = [n for n in g if n[2] != 2]
        if not core or is_slide[i]:
            continue
        cur = cnt[hcs[i]][0] / max(1, cnt[hcs[i]][1])
        target = M["hold_p"].get(str(hcs[i]), cur)
        holds = [n for n in core if n[2] == 1]
        if holds and cur > target and rng.random() > target / max(cur, 1e-6):
            for n in holds:
                n[2] = 0; n[3] = 0.0
        elif not holds and cur < target and nexts[i] >= 0.35 and len(core) <= 3 and rng.random() < (target - cur) / max(1 - cur, 1e-6):
            ratio = float(pick(rng, M["hold_ratio"], lambda k: 1.0 if float(k) >= 0.5 else 0.0)) if M["hold_ratio"] else 1.0
            low = min(core, key=lambda n: n[1])
            low[2] = 1
            low[3] = round(max(0.25, min(nexts[i] * 1.5, ratio * nexts[i])), 3)
    # удержание не должно накрывать ноту на той же позиции
    active = []
    for g in gs:
        t = g[0][0]
        active = [(p, e) for p, e in active if e > t]
        for n in g:
            if n[2] != 2 and any(p == n[1] for p, _ in active):
                n[1] = clamp(n[1] + (1 if n[1] < 10 else -1))
                if any(p == n[1] for p, _ in active):
                    n[1] = clamp(n[1] + (1 if n[1] < 9 else -2))
        for n in g:
            if n[2] == 1:
                active.append((n[1], t + n[3]))
    # --- 4. глиссандо
    flat = [(i, n) for i, g in enumerate(gs) for n in g if n[2] == 2]
    tot_groups = sum(1 for i, g in enumerate(gs) if any(n[2] != 2 for n in g) or is_slide[i])
    tg = {}
    for i in range(ng_):
        tg[gcs[i]] = tg.get(gcs[i], 0) + 1
    target_n = sum(M["slide_p"].get(str(c), 0.0) * v for c, v in tg.items())
    cur_n = len(flat)
    if cur_n > target_n and cur_n:
        keep_p = target_n / cur_n
        i = 0
        while i < ng_:
            if is_slide[i]:
                j = i
                while j + 1 < ng_ and is_slide[j + 1] and gaps[j + 1] < 0.3:
                    j += 1
                if rng.random() > keep_p:
                    for k in range(i, j + 1):
                        for n in gs[k]:
                            if n[2] == 2:
                                n[2] = 0; n[3] = 0.0
                i = j + 1
            else:
                i += 1
    elif cur_n < target_n:
        # быстрые отрезки из одиночных нот превращаются в глиссандо-пробеги шагом в 1 позицию (как в Pianista)
        cands = []
        i = 0
        while i < ng_:
            j = i
            while j + 1 < ng_ and len(gs[j + 1]) == 1 and len(gs[j]) == 1 and gaps[j + 1] < 0.3 and gs[j][0][2] == 0 and gs[j + 1][0][2] == 0:
                j += 1
            if j - i + 1 >= 4 and len(gs[i]) == 1:
                cands.append((i, j)); i = j + 1
            else:
                i += 1
        rng.shuffle(cands)
        need = target_n - cur_n
        for a, b in cands:
            if need <= 0:
                break
            run_len = min(b - a + 1, int(pick(rng, M["slide_run"], lambda k: 1.0 if int(k) >= 4 else 0.0)) if M["slide_run"] else 6)
            run_len = max(4, run_len)
            up = gs[b][0][1] >= gs[a][0][1]
            pos = gs[a][0][1]
            if pos > 8 and up: up = False
            if pos < 2 and not up: up = True
            made = 0
            for k in range(1, run_len):
                pos += 1 if up else -1
                if pos < 0 or pos > 10:
                    break
                gs[a + k][0][1] = pos
                gs[a + k][0][2] = 2; gs[a + k][0][3] = 0.0
                made += 1
            need -= made
    out = [n for g in gs for n in g]
    out.sort(key=lambda n: (n[0], n[1]))
    return [[round(n[0], 3), int(n[1]), int(n[2]), round(n[3], 3)] for n in out]

def _level(chart, dur):
    """Та же формула, что build_songs.level (не импортируем её: у build_songs тяжёлые зависимости)."""
    if not chart:
        return 1
    ts = sorted(c[0] for c in chart if c[2] != 2) + sorted(c[0] for c in chart if c[2] == 2)[::2]
    ts.sort()
    nps = len(ts) / max(30.0, dur)
    peak, j = 0, 0
    for i in range(len(ts)):
        while ts[i] - ts[j] > 4:
            j += 1
        peak = max(peak, i - j + 1)
    return round(nps * 1.0 + peak / 4 * 0.45, 3)

def _to_level(b, raw):
    lv = b["base"]
    for c in b["cut"]:
        if raw >= c:
            lv += 1
    return lv

def _refresh_index(sdir, idx, ids):
    """После перекладки пересчитать число нот и уровни. Пороги уровней пересчитываются по всему каталогу
    (те же доли, что в build_songs.SPLITS), чтобы уровни по-прежнему делились поровну."""
    splits = {"easy": (1, [0.25, 0.5, 0.75]), "hard": (5, [0.25, 0.5, 0.75]), "virt": (9, [0.5, 0.92])}
    items = {}
    for e in idx:
        p = os.path.join(sdir, e["id"] + ".json")
        item = json.load(open(p, encoding="utf-8"))
        if e["id"] in ids:
            item["raw"] = {k: _level(item[k], item["duration"]) for k in splits}
            json.dump(item, open(p, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        items[e["id"]] = item
    bounds = {}
    for m, (base, qs) in splits.items():
        v = sorted(it["raw"][m] for it in items.values())
        bounds[m] = {"base": base, "cut": [v[min(len(v) - 1, int(q * len(v)))] for q in qs]}
    json.dump(bounds, open(os.path.join(sdir, "bounds.json"), "w", encoding="utf-8"), indent=1)
    for e in idx:
        item = items[e["id"]]
        e["easy"], e["hard"], e["virt"] = len(item["easy"]), len(item["hard"]), len(item["virt"])
        e["level"] = {k: _to_level(bounds[k], item["raw"][k]) for k in splits}
    json.dump(idx, open(os.path.join(sdir, "index.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=0, separators=(",", ":"))

def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry" in sys.argv
    model = json.load(open(MODEL, encoding="utf-8"))
    sdir = os.path.join(ROOT, "songs")
    idx = json.load(open(os.path.join(sdir, "index.json"), encoding="utf-8"))
    ids = args or [s["id"] for s in idx if not s.get("pianista")]
    done = 0
    for sid in ids:
        p = os.path.join(sdir, sid + ".json")
        if not os.path.exists(p):
            continue
        item = json.load(open(p, encoding="utf-8"))
        if item.get("learned") == model["version"] or int(item.get("grid", 7)) != 11:
            continue
        for key, mode in KEY_MODE.items():
            rng = random.Random(zlib.crc32(("%s|%s" % (sid, key)).encode()))
            item[key] = restyle(item[key], model[mode], rng)
        item["learned"] = model["version"]
        if not dry:
            json.dump(item, open(p, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        done += 1
    if done and not dry:
        _refresh_index(sdir, idx, set(ids))
    print("обработано произведений:", done)
    return 0

if __name__ == "__main__":
    sys.exit(main())
