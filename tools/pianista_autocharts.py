#!/usr/bin/env python3
"""Автокарты 4key из .ogg: onset detection + раскладка по высоте тона.
Запуск: python3 -I make_autocharts.py <pack_dir> <out_dir> [--all]
Без --all создаются карты только для треков, у которых нет charts/{id}_4key.json.
"""
import json, os, subprocess, sys
from multiprocessing import Pool
import numpy as np
from scipy.signal import find_peaks

SR = 22050
N_FFT = 2048
HOP = 256            # ~11.6 мс на кадр
MIN_GAP_MS = 170     # минимум между нотами
MAX_PER_SEC = 4.5    # потолок плотности в любом окне 1 с
START_MS = 2000      # первые 2 с — разгон
TAIL_MS = 1500


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


def stft_mag(x):
    win = np.hanning(N_FFT).astype(np.float32)
    pad = np.pad(x, (N_FFT // 2, N_FFT // 2))
    n = 1 + (len(pad) - N_FFT) // HOP
    idx = np.arange(N_FFT)[None, :] + HOP * np.arange(n)[:, None]
    return np.abs(np.fft.rfft(pad[idx] * win, axis=1))


def analyze(path):
    x = decode(path)
    dur_ms = int(len(x) / SR * 1000)
    S = stft_mag(x)                                  # (frames, bins)
    freqs = np.fft.rfftfreq(N_FFT, 1 / SR)
    band = (freqs >= 60) & (freqs <= 5000)
    L = np.log1p(30.0 * S[:, band])
    flux = np.maximum(L[1:] - L[:-1], 0).sum(axis=1)
    flux = np.concatenate([[0], flux])
    flux = np.convolve(flux, np.hanning(5) / np.hanning(5).sum(), mode="same")
    fps = SR / HOP

    # адаптивный порог: локальная медиана + k * локальный разброс (окно ~1 с)
    w = int(fps * 1.0)
    pad = np.pad(flux, (w, w), mode="edge")
    from numpy.lib.stride_tricks import sliding_window_view
    win = sliding_window_view(pad, 2 * w + 1)[::1][:len(flux)]
    med = np.median(win, axis=1)
    mad = np.median(np.abs(win - med[:, None]), axis=1)
    thr = med + 1.6 * mad + 0.02 * flux.max()

    peaks, props = find_peaks(flux, height=thr[:len(flux)] if False else None,
                              distance=max(1, int(MIN_GAP_MS / 1000 * fps)))
    peaks = np.array([p for p in peaks if flux[p] > thr[p]], dtype=int)
    times = peaks / fps * 1000.0
    strength = flux[peaks] if len(peaks) else np.array([])

    # темп по автокорреляции onset-огибающей (только для поля bpm)
    env = flux - flux.mean()
    ac = np.correlate(env, env, mode="full")[len(env) - 1:]
    lo, hi = int(fps * 60 / 180), int(fps * 60 / 60)
    lag = lo + int(np.argmax(ac[lo:hi]))
    bpm = round(60.0 * fps / lag, 1)

    # доминирующая частота на онсете (60–2500 Гц) -> высота тона
    pb = (freqs >= 60) & (freqs <= 2500)
    pf = freqs[pb]
    pitch = []
    for p in peaks:
        seg = S[min(p + 2, len(S) - 1), :][pb]
        pitch.append(float(np.log2(pf[int(np.argmax(seg))])))
    return dur_ms, times, strength, np.array(pitch), bpm


def select(times, strength, pitch, dur_ms):
    keep = [i for i, t in enumerate(times) if START_MS <= t <= dur_ms - TAIL_MS]
    times, strength, pitch = times[keep], strength[keep], pitch[keep]
    # потолок плотности: в любом окне 1 с оставляем самые сильные
    order = np.argsort(-strength)
    chosen = []
    for i in order:
        t = times[i]
        near = sum(1 for j in chosen if abs(times[j] - t) < 1000)
        if near < MAX_PER_SEC:
            chosen.append(i)
    chosen.sort(key=lambda i: times[i])
    return times[chosen], pitch[chosen]


def assign_lanes(pitch):
    if len(pitch) == 0:
        return []
    q = np.quantile(pitch, [0.25, 0.5, 0.75])
    lanes = [int(np.searchsorted(q, p)) for p in pitch]   # 0..3
    # не больше 3 одинаковых дорожек подряд
    for i in range(3, len(lanes)):
        if lanes[i] == lanes[i - 1] == lanes[i - 2] == lanes[i - 3]:
            lanes[i] = lanes[i] + 1 if lanes[i] < 3 else lanes[i] - 1
    return lanes


def build(args):
    song_id, ogg, out_path = args
    try:
        dur_ms, times, strength, pitch, bpm = analyze(ogg)
        t, p = select(times, strength, pitch, dur_ms)
        lanes = assign_lanes(p)
        notes = [{"time_ms": int(round(a)), "lane": int(l) + 1, "type": "tap"}
                 for a, l in zip(t, lanes)]
        data = {"song_id": str(song_id), "bpm": bpm, "generated": True,
                "generator": "onset-v1", "notes": notes}
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
        return song_id, len(notes), dur_ms, bpm
    except Exception as e:  # один плохой трек не останавливает остальные
        return song_id, -1, 0, str(e)


if __name__ == "__main__":
    pack, out = sys.argv[1], sys.argv[2]
    do_all = "--all" in sys.argv
    os.makedirs(out, exist_ok=True)
    music = json.load(open(os.path.join(pack, "meta", "Music.json")))
    jobs = []
    for m in music:
        c = m["c"]
        have = os.path.exists(os.path.join(pack, "charts", f"{c}_4key.json"))
        ogg = os.path.join(pack, "audio", f"{c}.ogg")
        if (do_all or not have) and os.path.exists(ogg):
            jobs.append((c, ogg, os.path.join(out, f"{c}_4key.json")))
    with Pool(2) as pool:
        for r in pool.imap_unordered(build, jobs):
            print(*r, flush=True)
