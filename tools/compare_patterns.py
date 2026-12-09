#!/usr/bin/env python3
"""Сравнение рисунка: настоящие карты Pianista и карты Аллегро (до/после apply_patterns.py).
Запуск: compare_patterns.py <каталог real/> <каталог songs/> [только_не_pianista]"""
import glob, json, os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import learn_patterns as L

def jsd(a, b):
    ks = set(a) | set(b); sa = sum(a.values()) or 1; sb = sum(b.values()) or 1
    d = 0.0
    for k in ks:
        p = a.get(k, 0) / sa; q = b.get(k, 0) / sb; m = (p + q) / 2
        if p: d += 0.5 * p * math.log2(p / m)
        if q: d += 0.5 * q * math.log2(q / m)
    return d

def summarize(charts):
    S = L.stats_of(charts)
    dall = {}
    for c in S["delta"].values():
        for k, v in c.items(): dall[k] = dall.get(k, 0) + v
    return S, dall

def song_charts(songs_dir, key):
    idx = json.load(open(os.path.join(songs_dir, "index.json"), encoding="utf-8"))
    own = [s["id"] for s in idx if not s.get("pianista")]
    out = []
    for i in own:
        p = os.path.join(songs_dir, i + ".json")
        if os.path.exists(p):
            out.append(json.load(open(p, encoding="utf-8"))[key])
    return out

def main() -> int:
    real = L.load_real(sys.argv[1])
    songs_dir = sys.argv[2]
    print("%-7s | %-22s | повтор | аккорды | удерж. | глисс. | JSD шагов к Pianista" % ("сложн.", "источник"))
    for d, key in (("light", "easy"), ("normal", "hard"), ("tech", "virt")):
        Sr, dr = summarize(real[d])
        Sa, da = summarize(song_charts(songs_dir, key))
        for name, S, dd in (("Pianista", Sr, dr), ("Аллегро (не Pianista)", Sa, da)):
            ch = sum(S["chord_p"].values()) / max(1, sum(S["chord_n"].values()))
            ho = sum(S["hold_p"].values()) / max(1, sum(S["hold_n"].values()))
            sl = sum(S["slide_p"].values()) / max(1, sum(S["slide_n"].values()))
            print("%-7s | %-22s | %.3f  | %.3f   | %.3f  | %.3f  | %s" % (d, name, S["repeat"][0] / max(1, S["repeat"][1]), ch, ho, sl,
                  "—" if S is Sr else "%.4f" % jsd(dr, dd)))
    return 0

if __name__ == "__main__":
    sys.exit(main())
