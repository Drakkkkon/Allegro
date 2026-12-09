#!/usr/bin/env python3
"""Поиск и привязка записей (ogg/mp3) к произведениям Allegro, только фортепиано.

Этапы:
  find   — подобрать файл на archive.org (пока: полное собрание Шопена Musopen, по номеру opus)
  fetch  — скачать и перекодировать в ogg 192 кбит/с
  align  — сопоставить ноты записи с нотами произведения (хрома + DTW) и пересчитать время нот
Запуск: python3 tools/find_recordings.py all --composer Шопен --out /tmp/rec
Отчёт: out/report.json (cost — средняя косинусная дистанция; чем меньше, тем надёжнее)."""
import argparse, glob, json, os, re, subprocess, sys, urllib.parse
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IA = "https://archive.org"
SOURCES = {"Шопен": "musopen-chopin-complete-works-flac"}
LEAD = 3.0          # время первой ноты в song.music начинается с 3 с
SR, HOP = 22050, 2205   # 10 кадров в секунду

def songs(composer):
    for f in sorted(glob.glob(os.path.join(ROOT, "songs", "*.json"))):
        if f.endswith(("index.json", "bounds.json", "catalog.json")):
            continue
        d = json.load(open(f, encoding="utf-8"))
        if d.get("pianista") or composer not in d.get("composer", ""):
            continue
        yield d

def opkey(s):
    m = re.search(r"op\.?\s*(\d+)(?:[\s,\-–]*(?:№|no\.?)\s*(\d+))?", s, re.I)
    return (int(m.group(1)), int(m.group(2)) if m.group(2) else 0) if m else None

def curl(url, out):
    subprocess.run(["curl", "-sL", "--fail", "-o", out, url], check=True)

def listing(item, cache):
    p = os.path.join(cache, item + ".json")
    if not os.path.exists(p):
        os.makedirs(cache, exist_ok=True)
        curl(f"{IA}/metadata/{item}", p)
    return [x["name"] for x in json.load(open(p))["files"] if x["name"].lower().endswith((".mp3", ".ogg"))]

SKIP = re.compile(r"cello|concerto|trio|orchestra|quartet|duo|flute|violin|song|arrangement|variation", re.I)

def find(composer, out):
    item = SOURCES[composer]
    files = listing(item, out)
    by = {}
    for n in files:
        if SKIP.search(n):
            continue
        k = opkey(n)
        if k:
            by.setdefault(k, []).append(n)
    res = {}
    for d in songs(composer):
        k = opkey(d["title"])
        cand = by.get(k, []) if k else []
        # соната: часть определяется по тексту названия
        if cand and len(cand) > 1:
            pass
        res[d["id"]] = {"title": d["title"], "item": item, "file": cand[0] if len(cand) == 1 else None, "cands": cand}
    json.dump(res, open(os.path.join(out, "found.json"), "w"), ensure_ascii=False, indent=1)
    ok = sum(1 for v in res.values() if v["file"])
    print(f"найдено {ok} из {len(res)}; неоднозначно {sum(1 for v in res.values() if len(v['cands'])>1)}; нет {sum(1 for v in res.values() if not v['cands'])}")
    return res

def fetch(res, out):
    os.makedirs(os.path.join(out, "src"), exist_ok=True)
    for sid, v in res.items():
        if not v["file"]:
            continue
        dst = os.path.join(out, "src", sid + os.path.splitext(v["file"])[1])
        if not os.path.exists(dst) or os.path.getsize(dst) < 1000:
            try:
                curl(f"{IA}/download/{v['item']}/{urllib.parse.quote(v['file'])}", dst)
            except Exception as e:
                print("ошибка загрузки", sid, e); continue
        v["src"] = dst

def note_chroma(music, n):
    c = np.zeros((12, n), dtype=np.float32)
    for t, dur, p, vel in music:
        i0 = int(round(t * 10)); i1 = min(n, i0 + max(1, int(round(min(dur, 2.0) * 10))))
        if i0 < n:
            c[int(p) % 12, i0:i1] += vel / 100.0
    return c / (np.linalg.norm(c, axis=0, keepdims=True) + 1e-6)

def align(d, src):
    import librosa
    y, _ = librosa.load(src, sr=SR, mono=True)
    ch = librosa.feature.chroma_cqt(y=y, sr=SR, hop_length=HOP, tuning=0.0)
    ch = np.power(ch / (ch.max(axis=0, keepdims=True) + 1e-6), 2.0)
    ch = ch / (np.linalg.norm(ch, axis=0, keepdims=True) + 1e-6)
    music = d["music"]
    n = int(max(m[0] + m[1] for m in music) * 10) + 5
    q = note_chroma(music, n)
    first = int(music[0][0] * 10); q = q[:, first:]      # без вступительной паузы
    D, wp = librosa.sequence.dtw(X=q, Y=ch, metric="euclidean", subseq=True, step_sizes_sigma=np.array([[1, 1], [1, 2], [2, 1]]), weights_add=np.array([0, 0.15, 0.15]), weights_mul=np.array([1.0, 1.0, 1.0]))
    wp = wp[::-1]
    cost = float(np.mean([1 - float(q[:, i] @ ch[:, j]) for i, j in wp]))
    # i (кадры произведения от первой ноты) -> j (кадры записи)
    xs, ys = {}, {}
    for i, j in wp:
        xs.setdefault(i, []).append(j)
    ii = np.array(sorted(xs)); jj = np.array([np.median(xs[i]) for i in ii], dtype=float)
    jj = np.maximum.accumulate(jj)
    def f(t):   # время в произведении -> время в записи (с)
        return float(np.interp((t - music[0][0]) * 10, ii, jj)) / 10.0
    ratio = (jj[-1] - jj[0]) / max(1.0, (ii[-1] - ii[0]))
    return f, cost, ratio, len(y) / SR

def apply(d, f, src, out, sid):
    t0 = f(d["music"][0][0]); t1 = f(d["music"][-1][0] + d["music"][-1][1])
    start = max(0.0, t0 - LEAD)
    end = t1 + 4.0
    os.makedirs(os.path.join(out, "ogg"), exist_ok=True)
    dst = os.path.join(out, "ogg", sid + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{start:.2f}", "-to", f"{end:.2f}", "-i", src, "-vn", "-ac", "2", "-c:a", "libvorbis", "-b:a", "192k", dst], check=True)
    def w(t): return round(f(t) - start, 3)
    nd = json.loads(json.dumps(d))
    def warp(lst, tidx=0, durs=()):
        for x in lst:
            t, e = x[tidx], x[tidx] + (x[1] if tidx == 0 and len(x) > 1 and lst is nd["music"] else 0)
            a = w(t)
            if lst is nd["music"]:
                x[1] = round(max(0.05, w(t + x[1]) - a), 3)
            x[0] = a
    warp(nd["music"])
    nd["duration"] = round(end - start, 1)
    nd["track"] = "ogg/%s.ogg" % sid
    return nd, dst

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("step", choices=["find", "all"])
    ap.add_argument("--composer", default="Шопен")
    ap.add_argument("--out", default="/tmp/rec")
    ap.add_argument("--limit", type=int, default=0)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    res = find(a.composer, a.out)
    if a.step == "find":
        return
    items = [(k, v) for k, v in res.items() if v["file"]]
    if a.limit:
        items = items[:a.limit]
    fetch(dict(items), a.out)
    rep = {}
    for sid, v in items:
        src = os.path.join(a.out, "src", sid + os.path.splitext(v["file"])[1])
        if not os.path.exists(src):
            continue
        d = json.load(open(os.path.join(ROOT, "songs", sid + ".json"), encoding="utf-8"))
        try:
            f, cost, ratio, rl = align(d, src)
        except Exception as e:
            rep[sid] = {"error": str(e)}; print(sid, "ошибка", e); continue
        rep[sid] = {"title": d["title"], "cost": round(cost, 3), "tempo_ratio": round(ratio, 2), "rec_len": round(rl, 1), "song_len": d["duration"]}
        print(sid, rep[sid])
        json.dump(rep, open(os.path.join(a.out, "report.json"), "w"), ensure_ascii=False, indent=1)
if __name__ == "__main__":
    main()
