#!/usr/bin/env python3
"""Самообучение на нотных рисунках Pianista.
Читает настоящие карты (формат Аллегро: [t, поз 0..11, тип, дл.]) из каталога real/ и собирает ТОЛЬКО статистику рисунка:
какие шаги по сетке следуют друг за другом при разных паузах, как строятся аккорды, как часто и где идут удержания,
какой длины и шага глиссандо-пробеги. Сами карты в модель не попадают — это таблицы вероятностей (pattern_model.json).
Запуск: learn_patterns.py <каталог real/> <куда pattern_model.json>
Применение к остальным произведениям: apply_patterns.py."""
import glob, json, math, os, sys, collections

DIFFS = ["light", "normal", "tech"]
GAP_EDGES = [0.14, 0.25, 0.45, 0.9]          # границы классов паузы, с
HOLD_EDGES = [0.4, 0.8, 1.6]                  # классы паузы до следующей ноты (для удержаний)

def gap_class(g, edges=GAP_EDGES):
    for i, e in enumerate(edges):
        if g <= e:
            return i
    return len(edges)

def dbucket(d):
    if d is None: return "s"            # старт
    if d == 0: return "0"
    if d <= -3: return "--"
    if d < 0: return "-"
    if d < 3: return "+"
    return "++"

def groups_of(notes):
    notes = sorted(notes, key=lambda n: (n[0], n[1]))
    out, cur = [], []
    for n in notes:
        if cur and n[0] - cur[0][0] < 0.02:
            cur.append(n)
        else:
            if cur: out.append(cur)
            cur = [n]
    if cur: out.append(cur)
    return out

def melody_pos(g):
    """Опорная нота группы — самая высокая тап/удержание, не глиссандо."""
    cand = [n for n in g if n[2] != 2] or g
    return max(n[1] for n in cand)

def stats_of(charts):
    """charts: список карт. Возвращает счётчики для обучения и для сравнения."""
    S = {"delta": collections.defaultdict(collections.Counter), "chord_p": collections.Counter(), "chord_n": collections.Counter(),
         "chord_iv": collections.Counter(), "hold_p": collections.Counter(), "hold_n": collections.Counter(),
         "hold_ratio": collections.Counter(), "slide_run": collections.Counter(), "slide_step": collections.Counter(),
         "slide_p": collections.Counter(), "slide_n": collections.Counter(), "pos": collections.Counter(), "notes": 0,
         "repeat": [0, 0]}
    for notes in charts:
        gs = groups_of(notes)
        prev = None; prevd = None
        run = 0; lastslide = None
        for i, g in enumerate(gs):
            t = g[0][0]
            gap = t - gs[i - 1][0][0] if i else 1.0
            ngap = gs[i + 1][0][0] - t if i + 1 < len(gs) else 2.0
            gc = gap_class(gap)
            slides = [n for n in g if n[2] == 2]
            S["slide_n"][gc] += 1
            if slides:
                S["slide_p"][gc] += 1
                p = slides[0][1]
                if lastslide is not None and gap < 0.3:
                    S["slide_step"][max(-3, min(3, p - lastslide))] += 1
                    run += 1
                else:
                    if run: S["slide_run"][min(run + 1, 24)] += 1
                    run = 0
                lastslide = p
            else:
                if run: S["slide_run"][min(run + 1, 24)] += 1
                run = 0; lastslide = None
            for n in g:
                S["pos"][min(n[1], 10)] += 1; S["notes"] += 1
            core = [n for n in g if n[2] != 2]
            if core:
                S["chord_n"][gc] += 1
                if len(core) > 1:
                    S["chord_p"][gc] += 1
                    ps = sorted(min(n[1], 10) for n in core)
                    S["chord_iv"][ps[1] - ps[0]] += 1
                hc = gap_class(ngap, HOLD_EDGES)
                S["hold_n"][hc] += 1
                for n in core:
                    if n[2] == 1 and n[3] > 0:
                        S["hold_p"][hc] += 1
                        S["hold_ratio"][round(min(n[3] / max(ngap, 0.05), 3.0) * 4) / 4] += 1
                        break
            m = min(melody_pos(g), 10)
            if prev is not None:
                d = m - prev
                S["delta"]["%d|%s" % (gc, dbucket(prevd))][max(-10, min(10, d))] += 1
                S["repeat"][0] += (d == 0); S["repeat"][1] += 1
                prevd = d
            prev = m
        if run: S["slide_run"][min(run + 1, 24)] += 1
    return S

def to_model(S, min_count=3):
    def table(c): return sorted([[k, v] for k, v in c.items() if v >= min_count], key=lambda a: -a[1])
    def rate(p, n): return {str(k): round(p[k] / n[k], 4) for k in n if n[k] >= 20}
    return {
        "delta": {k: table(v) for k, v in S["delta"].items() if sum(v.values()) >= 20},
        "chord_p": rate(S["chord_p"], S["chord_n"]), "chord_iv": table(S["chord_iv"]),
        "hold_p": rate(S["hold_p"], S["hold_n"]), "hold_ratio": table(S["hold_ratio"]),
        "slide_p": rate(S["slide_p"], S["slide_n"]), "slide_run": table(S["slide_run"]), "slide_step": table(S["slide_step"]),
        "pos": table(S["pos"]), "repeat": round(S["repeat"][0] / max(1, S["repeat"][1]), 4), "notes": S["notes"],
    }

def load_real(real_dir):
    by = {d: [] for d in DIFFS}
    for f in glob.glob(os.path.join(real_dir, "*_*.json")):
        d = os.path.basename(f).rsplit("_", 1)[1][:-5]
        if d in by:
            by[d].append(json.load(open(f, encoding="utf-8"))["notes"])
    return by

def main() -> int:
    real_dir, out = sys.argv[1], sys.argv[2]
    by = load_real(real_dir)
    model = {"version": 1, "source": "статистика рисунка настоящих карт Pianista (без самих нот)", "gap_edges": GAP_EDGES, "hold_edges": HOLD_EDGES}
    for d in DIFFS:
        S = stats_of(by[d])
        model[d] = to_model(S)
        print("%-7s карт %3d нот %7d  повтор %.2f  аккорды %.2f  удержания %.2f  глиссандо %.2f" % (
            d, len(by[d]), S["notes"], model[d]["repeat"],
            sum(S["chord_p"].values()) / max(1, sum(S["chord_n"].values())),
            sum(S["hold_p"].values()) / max(1, sum(S["hold_n"].values())),
            sum(S["slide_p"].values()) / max(1, sum(S["slide_n"].values()))))
    json.dump(model, open(out, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    print("модель:", out, os.path.getsize(out) // 1024, "КБ")
    return 0

if __name__ == "__main__":
    sys.exit(main())
