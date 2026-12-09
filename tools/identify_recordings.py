#!/usr/bin/env python3
"""Опознание записей по звучанию (без разбора названий): для каждого произведения композитора
берём дорожки из заданных сборок archive.org, быстро отбираем кандидатов по среднему хроматическому
профилю и длительности, затем проверяем выравниванием DTW. Принимаем при cost < 0.35.
Запуск: python3 tools/identify_recordings.py --composer Бетховен --out /tmp/id_bee --item <id> [--item <id> ...]"""
import argparse, glob, json, os, subprocess, sys, urllib.parse
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import find_recordings as fr

def tracks(item, cache):
    names = fr.listing(item, cache)
    meta = json.load(open(os.path.join(cache, item + ".json")))
    size = {x["name"]: int(x.get("size", 0) or 0) for x in meta["files"]}
    seen, out = set(), []
    for n in names:
        base = n.rsplit(".", 1)[0]
        if base in seen or size.get(n, 0) < 300_000 or size.get(n, 0) > 150_000_000:
            continue
        if "/" in n and False:
            pass
        seen.add(base); out.append(n)
    return out

def get_track(item, name, out):
    d = os.path.join(out, "tr"); os.makedirs(d, exist_ok=True)
    import hashlib
    safe = (item + "__" + name).replace("/", "_")
    if len(safe) > 150:
        safe = hashlib.md5((item + name).encode()).hexdigest() + ".mp3"
    dst = os.path.join(d, safe)
    feat = dst + ".npz"
    if os.path.exists(feat):
        z = np.load(feat); return dst, z["ch"], float(z["rl"])
    if not os.path.exists(dst) or os.path.getsize(dst) < 1000:
        fr.curl(f"{fr.IA}/download/{item}/{urllib.parse.quote(name, safe='/')}", dst)
    ch, rl = fr.load_chroma(dst)
    np.savez(feat, ch=ch, rl=rl)
    return dst, ch, rl

def song_profile(d):
    v = np.zeros(12)
    for t, dur, p, vel in d["music"]:
        v[int(p) % 12] += dur * vel
    return v / (np.linalg.norm(v) + 1e-9)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--composer", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--item", action="append", required=True)
    ap.add_argument("--max_tracks", type=int, default=400)
    ap.add_argument("--skip", default="", help="файл JSON с id уже готовых произведений")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    done = set(json.load(open(a.skip))) if a.skip and os.path.exists(a.skip) else set()
    pool = []
    for item in a.item:
        for n in tracks(item, a.out)[:a.max_tracks]:
            try:
                dst, ch, rl = get_track(item, n, a.out)
            except Exception as e:
                print("пропуск", item, n[:50], e); continue
            pool.append({"item": item, "name": n, "src": dst, "ch": ch, "rl": rl, "prof": ch.mean(axis=1) / (np.linalg.norm(ch.mean(axis=1)) + 1e-9)})
        print(item, "дорожек", len(pool), flush=True)
    rep = {}
    for d in fr.songs(a.composer):
        if d["id"] in done or not d.get("music"):
            continue
        sp = song_profile(d); dur = d["duration"] - 3
        cands = []
        for t in pool:
            r = t["rl"] / max(1.0, dur)
            if not (0.6 <= r <= 2.2) or dur * 10 * t['ch'].shape[1] > 45e6:
                continue
            cands.append((float(sp @ t["prof"]), t))
        cands.sort(key=lambda x: -x[0])
        best = None
        for sc, t in cands[:4]:
            try:
                f, cost, ratio, rl = fr.align_from(d, t["ch"], t["rl"])
            except Exception:
                continue
            if best is None or cost < best[0]:
                best = (cost, ratio, f, t)
        if best is None:
            continue
        cost, ratio, f, t = best
        ok = bool(cost < 0.35 and 0.8 <= ratio <= 1.25)
        rep[d["id"]] = {"title": d["title"], "cost": round(float(cost), 3), "ratio": round(float(ratio), 2), "src": t["name"], "item": t["item"], "ok": ok}
        print(d["id"], rep[d["id"]], flush=True)
        if ok:
            nd, _ = fr.apply(d, f, t["src"], a.out, d["id"])
            os.makedirs(os.path.join(a.out, "songs"), exist_ok=True)
            json.dump(nd, open(os.path.join(a.out, "songs", d["id"] + ".json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        json.dump(rep, open(os.path.join(a.out, "report.json"), "w"), ensure_ascii=False, indent=1)

if __name__ == "__main__":
    main()
