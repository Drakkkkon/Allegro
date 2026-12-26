"""Перевод чартов Аллегро на сетку из 11 позиций (новая механика нот, 2.3.0).

Каждая нота чарта сопоставляется с нотой MIDI (по времени и порядку дорожек), позиция 0..10 считается
по высоте звука внутри фразы (±2.5 с) и смешивается с прежней дорожкой (ориентир руки). Чётные позиции —
центры клавиш в режиме 6 клавиш, нечётные — между двумя клавишами. Аккорды разводятся минимум на 2 позиции,
быстрый повтор одной ноты — соседние позиции, пассажи (бывшие цепочки «глиссандо») — непрерывное глиссандо:
первая нота — обычная, дальше точки, которые проводятся пальцем.
Формат ноты: [t, позиция, тип, длительность]; тип 0 — тап, 1 — удержание, 2 — глиссандо.
Запуск: python3 tools/grid_convert.py [id ...]  (без аргументов — все songs/*.json, у которых нет "grid": 11)
"""
import bisect, json, os, sys

GRID = 11
OLD_LANES = 7
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _range(mt, mp, t, win=2.5):
    a = bisect.bisect_left(mt, t - win)
    b = bisect.bisect_right(mt, t + win)
    ps = sorted(mp[a:b])
    if not ps:
        return 48, 72
    lo = ps[int(len(ps) * 0.08)]
    hi = ps[min(len(ps) - 1, int(len(ps) * 0.92))]
    if hi - lo < 12:
        mid = (hi + lo) / 2
        lo, hi = mid - 6, mid + 6
    return lo, hi


def convert(chart, music):
    """chart: [[t, lane 0..6, type, dur]] → [[t, pos 0..10, type 0/1/2, dur]]."""
    if not chart:
        return []
    music = sorted(music)
    mt = [m[0] for m in music]
    mp = [m[2] for m in music]
    notes = sorted(([float(c[0]), int(c[1]), int(c[2]), float(c[3])] for c in chart), key=lambda c: (c[0], c[1]))
    # группы одновременных нот
    groups, i = [], 0
    while i < len(notes):
        g = [notes[i]]
        i += 1
        while i < len(notes) and notes[i][0] - g[0][0] < 0.02:
            g.append(notes[i])
            i += 1
        groups.append(g)
    out = []
    prev = None          # (t, pitch, pos)
    for g in groups:
        t = g[0][0]
        a = bisect.bisect_left(mt, t - 0.045)
        b = bisect.bisect_right(mt, t + 0.045)
        cand = sorted(set(mp[a:b]))
        lo, hi = _range(mt, mp, t)
        g.sort(key=lambda c: c[1])
        poss = []
        for k, c in enumerate(g):
            lane = max(0, min(OLD_LANES - 1, c[1]))
            guide = lane * (GRID - 1) / (OLD_LANES - 1)
            if cand:
                if len(g) == 1:
                    idx = round(lane / (OLD_LANES - 1) * (len(cand) - 1))
                else:
                    idx = round(k * (len(cand) - 1) / (len(g) - 1))
                p = cand[max(0, min(len(cand) - 1, idx))]
                pf = (GRID - 1) * (p - lo) / max(1.0, hi - lo)
                pos = 0.55 * pf + 0.45 * guide
            else:
                p = None
                pos = guide
            pos = int(round(max(0, min(GRID - 1, pos))))
            # быстрый повтор той же высоты — соседняя позиция (чередование), медленный — та же
            if len(g) == 1 and prev and p is not None and p == prev[1]:
                if t - prev[0] < 0.24:
                    pos = prev[2] + (1 if prev[2] < GRID - 1 and (len(out) % 2 == 0 or prev[2] == 0) else -1)
                else:
                    pos = prev[2]
            # направление по высоте сохраняем
            elif len(g) == 1 and prev and p is not None and prev[1] is not None:
                if (p - prev[1]) * (pos - prev[2]) < 0 or (p != prev[1] and pos == prev[2]):
                    pos = max(0, min(GRID - 1, prev[2] + (1 if p > prev[1] else -1)))
            poss.append(pos)
            if len(g) == 1:
                prev = (t, p, pos)
        # аккорды: позиции строго возрастают с шагом ≥ 2 и помещаются в сетку
        if len(poss) > 1:
            poss.sort()
            for k in range(1, len(poss)):
                poss[k] = max(poss[k], poss[k - 1] + 2)
            over = poss[-1] - (GRID - 1)
            if over > 0:
                poss = [max(0, q - over) for q in poss]
                for k in range(1, len(poss)):
                    poss[k] = max(poss[k], poss[k - 1] + 2)
                poss = [min(GRID - 1, q) for q in poss]
            prev = (t, None, poss[-1])
        for c, pos in zip(g, poss):
            typ = c[2] if c[2] in (0, 1, 2) else 0
            out.append([round(c[0], 3), pos, typ, round(c[3], 3) if typ == 1 else 0.0])
    _smooth_slides(out)
    return out


def _smooth_slides(out):
    """Цепочки бывших «глиссандо» (тип 2): первая нота — тап, дальше точки с шагом 1 в одну сторону."""
    i = 0
    n = len(out)
    while i < n:
        if out[i][2] != 2:
            i += 1
            continue
        j = i
        while j + 1 < n and out[j + 1][2] == 2 and out[j + 1][0] - out[j][0] < 0.25:
            j += 1
        run = out[i:j + 1]
        if len(run) < 3:
            for c in run:
                c[2] = 0
        else:
            d = 1 if run[-1][1] >= run[0][1] else -1
            start = run[0][1]
            if d > 0:
                start = min(start, GRID - len(run)) if len(run) <= GRID else 0
            else:
                start = max(start, len(run) - 1) if len(run) <= GRID else GRID - 1
            pos = start
            for k, c in enumerate(run):
                c[1] = pos
                nxt = pos + d
                if not 0 <= nxt < GRID:
                    d = -d
                    nxt = pos + d
                pos = nxt
            run[0][2] = 0
        i = j + 1


def convert_song(item):
    if item.get('grid') == GRID:
        return False
    music = item.get('music', [])
    for m in ('easy', 'hard', 'virt'):
        if m in item:
            item[m] = convert(item[m], music)
    item['grid'] = GRID
    return True


def main():
    ids = set(sys.argv[1:])
    d = os.path.join(ROOT, 'songs')
    n = 0
    for f in sorted(os.listdir(d)):
        if not f.endswith('.json') or f in ('catalog.json', 'index.json', 'bounds.json'):
            continue
        if ids and f[:-5] not in ids:
            continue
        p = os.path.join(d, f)
        item = json.load(open(p, encoding='utf-8'))
        if not isinstance(item, dict) or 'music' not in item:
            continue
        if convert_song(item):
            json.dump(item, open(p, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
            n += 1
    print('переведено на сетку %d: %d песен' % (GRID, n))


if __name__ == '__main__':
    main()
