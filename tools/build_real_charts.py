#!/usr/bin/env python3
"""Личная сборка: настоящие карты Pianista (три сложности) -> godot/data/pianista/real/{track}_{light|normal|tech}.json.
Источник — каталог, собранный проектом pianista_godot (data/catalog.json + data/charts/*.json).
Формат карты Аллегро: [t_сек, позиция 0..11, тип (0 тап, 1 удержание, 2 глиссандо), длительность_сек].
Маркеры в карты не попадают, особые ноты играются как тапы. В публичную сборку и в репозиторий это не кладётся.
Запуск: build_real_charts.py <pianista_godot/data> <куда: godot/data/pianista> [--by-pattern]"""
import json, os, sys

DIFF = {"Light": "light", "Normal": "normal", "Technical": "tech"}

def main() -> int:
    by_pattern = "--by-pattern" in sys.argv     # для обучения: все 645 паттернов, имя файла = номер паттерна
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    src, dst = args[0], args[1]
    cat = json.load(open(os.path.join(src, "catalog.json"), encoding="utf-8"))["charts"]
    tracks = json.load(open(os.path.join(dst, "tracks.json"), encoding="utf-8"))
    have = {int(t["id"]) for t in tracks}
    out_dir = os.path.join(dst, "real")
    os.makedirs(out_dir, exist_ok=True)
    n = 0
    got = {}
    for x in cat:
        tid = int(x["track_id"])
        if tid not in have and not by_pattern:
            continue
        j = json.load(open(os.path.join(src, "charts", "%d.json" % x["pattern_id"]), encoding="utf-8"))
        notes = []
        for ms, lane, kind, dur in zip(j["time_ms"], j["lane"], j["note_type"], j["duration_ms"]):
            if lane < 0 or lane > 11:
                continue
            typ = 1 if (kind == 1 and dur > 0) else (2 if kind == 2 else 0)
            notes.append([round(ms / 1000.0, 3), int(lane), typ, round(dur / 1000.0, 3) if typ == 1 else 0.0])
        notes.sort(key=lambda a: (a[0], a[1]))
        d = DIFF[x["difficulty"]]
        with open(os.path.join(out_dir, "%d_%s.json" % (x["pattern_id"] if by_pattern else tid, d)), "w", encoding="utf-8") as f:
            json.dump({"track": tid, "difficulty": d, "pattern": x["pattern_id"], "bpm": j["bpm"], "notes": notes}, f, separators=(",", ":"))
        got.setdefault(tid, []).append(d)
        n += 1
    if by_pattern:
        print("charts", n)
        return 0
    for t in tracks:
        t["diffs"] = sorted(got.get(int(t["id"]), []), key=["light", "normal", "tech"].index)
    json.dump(tracks, open(os.path.join(dst, "tracks.json"), "w", encoding="utf-8"), ensure_ascii=False)
    print("charts", n, "tracks with 3 difficulties", sum(1 for v in got.values() if len(v) == 3), "of", len(have))
    return 0

if __name__ == "__main__":
    sys.exit(main())
