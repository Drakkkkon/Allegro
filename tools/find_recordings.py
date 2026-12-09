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
SOURCES = {"Шопен": ["musopen-chopin-complete-works-flac"], "Бах": ["bach-well-tempered-clavier-book-1"]}
LEAD = 3.0          # время первой ноты в song.music начинается с 3 с
SR, HOP = 22050, 2205   # 10 кадров в секунду

def songs(composer):  # composer — подстрока имени, например «Бах»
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

def bwvkey(s):
    m = re.search(r"BWV\s*(\d+)", s)
    if not m or "Анх" in s:
        return None
    kind = "fug" if re.search(r"Фуга|Fugue", s) and not re.search(r"Прелюдия|Prelude", s) else "prel"
    return (int(m.group(1)), kind)

KEYS = {"Шопен": opkey, "Бах": bwvkey}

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
    kf = KEYS[composer]
    by = {}
    for item in SOURCES[composer]:
        for n in listing(item, out):
            if SKIP.search(n):
                continue
            k = kf(n)
            if k:
                lst = by.setdefault(k, [])
                base = n.rsplit(".", 1)[0]
                if not any(b[1].rsplit(".", 1)[0] == base for b in lst):   # mp3 и ogg одной записи — один кандидат
                    lst.append((item, n))
    res = {}
    for d in songs(composer):
        k = kf(d["title"])
        cand = by.get(k, []) if k else []
        res[d["id"]] = {"title": d["title"], "item": cand[0][0] if len(cand) == 1 else None, "file": cand[0][1] if len(cand) == 1 else None, "cands": [c[1] for c in cand]}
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
                curl(f"{IA}/download/{v['item']}/{urllib.parse.quote(v['file'], safe="/")}", dst)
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

def load_chroma(src):
    import librosa
    y, _ = librosa.load(src, sr=SR, mono=True)
    step = HOP * 1200   # куски по ~2 минуты, чтобы не съесть память
    parts = []
    for a in range(0, len(y), step):
        seg = y[a:a + step + HOP * 20]
        c = librosa.feature.chroma_cqt(y=seg, sr=SR, hop_length=HOP, tuning=0.0)
        parts.append(c[:, :min(c.shape[1], (min(step, len(y) - a) + HOP - 1) // HOP)])
    ch = np.concatenate(parts, axis=1)
    ch = np.power(ch / (ch.max(axis=0, keepdims=True) + 1e-6), 2.0)
    ch = ch / (np.linalg.norm(ch, axis=0, keepdims=True) + 1e-6)
    return ch.astype(np.float32), len(y) / SR

def align(d, src):
    ch, rl = load_chroma(src)
    return align_from(d, ch, rl)

def align_from(d, ch, rec_len):
    import librosa
    music = d["music"]
    n = int(max(m[0] + m[1] for m in music) * 10) + 5
    q = note_chroma(music, n)
    first = int(music[0][0] * 10); q = q[:, first:]      # без вступительной паузы
    best = None
    for sub in (True, False):
        try:
            D, wp = librosa.sequence.dtw(X=q, Y=ch, metric="euclidean", subseq=sub, step_sizes_sigma=np.array([[1, 1], [1, 2], [2, 1]]), weights_add=np.array([0, 0.15, 0.15]), weights_mul=np.array([1.0, 1.0, 1.0]))
        except Exception:
            continue
        wp = wp[::-1]
        c = float(np.mean([1 - float(q[:, i] @ ch[:, j]) for i, j in wp]))
        if best is None or c < best[0]:
            best = (c, wp)
    cost, wp = best
    # i (кадры произведения от первой ноты) -> j (кадры записи)
    xs, ys = {}, {}
    for i, j in wp:
        xs.setdefault(i, []).append(j)
    ii = np.array(sorted(xs)); jj = np.array([np.median(xs[i]) for i in ii], dtype=float)
    jj = np.maximum.accumulate(jj)
    def f(t):   # время в произведении -> время в записи (с)
        return float(np.interp((t - music[0][0]) * 10, ii, jj)) / 10.0
    ratio = (jj[-1] - jj[0]) / max(1.0, (ii[-1] - ii[0]))
    return f, cost, ratio, rec_len

def apply(d, f, src, out, sid):
    import librosa
    y, _ = librosa.load(src, sr=SR, mono=True)
    from scipy.signal import find_peaks
    env = librosa.onset.onset_strength(y=y, sr=SR, hop_length=256)
    pk, _ = find_peaks(env, height=float(np.mean(env) + 0.5 * np.std(env)), distance=3)
    onsets = pk * 256.0 / SR
    m = d["music"]
    t0 = f(m[0][0]); t1 = f(m[-1][0] + m[-1][1])
    start = max(0.0, t0 - LEAD)
    end = min(len(y) / SR, t1 + 4.0)
    os.makedirs(os.path.join(out, "ogg"), exist_ok=True)
    dst = os.path.join(out, "ogg", sid + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{start:.2f}", "-to", f"{end:.2f}", "-i", src, "-vn", "-ac", "2", "-c:a", "libvorbis", "-b:a", "192k", dst], check=True)
    def snap(t):   # время в записи -> ближайшая атака в пределах 0.09 с
        i = int(np.searchsorted(onsets, t))
        c = [onsets[k] for k in (i - 1, i) if 0 <= k < len(onsets)]
        if c:
            o = min(c, key=lambda v: abs(v - t))
            if abs(o - t) <= 0.09:
                return float(o)
        return t
    nd = json.loads(json.dumps(d))
    for key in ("easy", "hard", "virt"):
        for x in nd[key]:
            a = snap(f(x[0]))
            e = f(d_end(x, 0) ) if False else None
            dur = x[3]
            x[3] = round(max(0.0, f(x[0] + dur) - f(x[0])), 3) if dur else 0.0
            x[0] = round(a - start, 3)
        nd[key].sort(key=lambda r: r[0])
    nd["music"] = []          # ноты звучат из записи, синтезатор не нужен
    nd["duration"] = round(end - start, 1)
    nd["track"] = sid
    return nd, dst

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("step", choices=["find", "all"])
    ap.add_argument("--composer", default="Шопен")
    ap.add_argument("--map", default="", help="JSON {id: {item, file}} — готовое соответствие (tools/recording_map.json)")
    ap.add_argument("--out", default="/tmp/rec")
    ap.add_argument("--limit", type=int, default=0)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    res = json.load(open(a.map, encoding="utf-8")) if a.map else find(a.composer, a.out)
    if a.step == "find" and not a.map:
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
        rep[sid] = {"title": d["title"], "cost": round(cost, 3), "tempo_ratio": round(float(ratio), 2), "rec_len": round(rl, 1), "song_len": d["duration"]}
        nd, _ = apply(d, f, src, a.out, sid)
        os.makedirs(os.path.join(a.out, "songs"), exist_ok=True)
        json.dump(nd, open(os.path.join(a.out, "songs", sid + ".json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        print(sid, rep[sid])
        json.dump(rep, open(os.path.join(a.out, "report.json"), "w"), ensure_ascii=False, indent=1)
if __name__ == "__main__":
    main()
