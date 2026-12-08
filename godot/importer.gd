class_name Importer
## Импорт MIDI → свой уровень (порт js/importer.js). Ноты: [t, dur, midi, vel]; клавиши: [t, lane, type, dur].
const LEAD := 3.0
const L := 7

static func parse_midi(b: PackedByteArray) -> Dictionary:
	if b.size() < 14 or b.slice(0, 4).get_string_from_ascii() != "MThd":
		return {"error": "Это не MIDI-файл"}
	var p := 0
	var hl := _u32(b, 4)
	var ntr := _u16(b, 10)
	var div := _u16(b, 12)
	p = 8 + hl
	if div & 0x8000:
		return {"error": "SMPTE-время не поддерживается"}
	var tempos := [[0, 500000]]
	var tracks := []
	var title := ""
	var tr := 0
	while tr < ntr and p + 8 <= b.size():
		var id := b.slice(p, p + 4).get_string_from_ascii()
		p += 4
		var ln := _u32(b, p)
		p += 4
		var end := mini(p + ln, b.size())
		if id != "MTrk":
			p = end
			continue
		var tick := 0
		var run := 0
		var on := {}
		var notes := []
		while p < end:
			var v := 0
			var c := 0
			while true:
				c = b[p]
				p += 1
				v = (v << 7) | (c & 127)
				if not (c & 128) or p >= end:
					break
			tick += v
			var st := int(b[p])
			if st & 0x80:
				p += 1
			else:
				st = run
			var ty := st & 0xf0
			var ch := st & 15
			if st == 0xff:
				var mt := int(b[p])
				p += 1
				var ml := 0
				while true:
					c = b[p]
					p += 1
					ml = (ml << 7) | (c & 127)
					if not (c & 128):
						break
				if mt == 0x51 and ml >= 3:
					tempos.append([tick, (int(b[p]) << 16) | (int(b[p + 1]) << 8) | int(b[p + 2])])
				if mt == 3 and title == "" and tr == 0:
					title = b.slice(p, p + ml).get_string_from_utf8()
				p += ml
				continue
			if st == 0xf0 or st == 0xf7:
				var sl := 0
				while true:
					c = b[p]
					p += 1
					sl = (sl << 7) | (c & 127)
					if not (c & 128):
						break
				p += sl
				continue
			run = st
			if ty == 0x90 or ty == 0x80:
				var nn := int(b[p])
				var vel := int(b[p + 1])
				p += 2
				var key := ch * 128 + nn
				if ty == 0x90 and vel > 0:
					if not on.has(key):
						on[key] = []
					on[key].append([tick, vel])
				elif on.has(key) and on[key].size() > 0:
					var o = on[key].pop_front()
					if ch != 9:
						notes.append([o[0], tick, nn, o[1]])
			elif ty == 0xc0 or ty == 0xd0:
				p += 1
			else:
				p += 2
		p = end
		tracks.append(notes)
		tr += 1
	tempos.sort_custom(func(a, c): return a[0] < c[0])
	var out := []
	for t in tracks:
		var arr := []
		for n in t:
			var a := _sec(tempos, n[0], div)
			arr.append([a, maxf(0.05, _sec(tempos, n[1], div) - a), n[2], n[3]])
		if arr.size() > 0:
			out.append(arr)
	var low := title.to_lower()
	if low.contains("track") or low.contains("untitled") or title.strip_edges() == "":
		title = ""
	return {"tracks": out, "beat": tempos[1 if tempos.size() > 1 else 0][1] / 1e6, "title": title}

static func _u32(b: PackedByteArray, o: int) -> int:
	return (int(b[o]) << 24) | (int(b[o + 1]) << 16) | (int(b[o + 2]) << 8) | int(b[o + 3])

static func _u16(b: PackedByteArray, o: int) -> int:
	return (int(b[o]) << 8) | int(b[o + 1])

static func _sec(tempos: Array, t: int, div: int) -> float:
	var s := 0.0
	var pt := 0
	var us := 500000
	for e in tempos:
		if e[0] > t:
			break
		s += float(e[0] - pt) * us
		pt = e[0]
		us = e[1]
	return (s + float(t - pt) * us) / div / 1e6

# ---------- генератор уровня ----------
static func _groups(notes: Array, eps: float) -> Array:
	var g := []
	for n in notes:
		if g.size() > 0 and n[0] - g[-1][0][0] < eps:
			g[-1].append(n)
		else:
			g.append([n])
	return g

class Chart:
	var notes := []
	var iv := []
	func _init() -> void:
		for l in Importer.L:
			iv.append([])
	func is_free(lane: int, t: float, gap: float) -> bool:
		if lane < 0 or lane >= Importer.L:
			return false
		var a: Array = iv[lane]
		var k := a.size() - 1
		while k >= 0 and k >= a.size() - 8:
			if a[k][0] - gap < t and t < a[k][1] + gap:
				return false
			k -= 1
		return true
	func place(t: float, lane: int, typ: int, dur: float, gap: float) -> int:
		var ok := is_free(lane, t, gap) and (typ != 1 or is_free(lane, t + dur, gap))
		if not ok:
			var found := false
			for d in [1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6]:
				if is_free(lane + d, t, gap) and (typ != 1 or is_free(lane + d, t + dur, gap)):
					lane += d
					found = true
					break
			if not found:
				return -1
		notes.append([snappedf(t + Importer.LEAD, 0.001), lane, typ, snappedf(dur, 0.001)])
		iv[lane].append([t, t + (dur if typ == 1 else 0.0)])
		return lane

static func _lane_of(seq: Array, i: int, lo: float, hi: float) -> int:
	var t: float = seq[i][0]
	var p: float = seq[i][2]
	var a := 1e9
	var b := -1e9
	var j := i
	while j >= 0 and seq[j][0] > t - 2.2:
		a = minf(a, seq[j][2])
		b = maxf(b, seq[j][2])
		j -= 1
	j = i
	while j < seq.size() and seq[j][0] < t + 2.2:
		a = minf(a, seq[j][2])
		b = maxf(b, seq[j][2])
		j += 1
	if b - a < 9.0:
		var m := (a + b) / 2.0
		a = m - 4.5
		b = m + 4.5
	return int(roundf(lo + (p - a) / (b - a) * (hi - lo)))

static func _sort_chart(a: Array) -> void:
	a.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))

static func _build_mode(mel: Array, acc: Array, beat: float, mode: String, gap: float) -> Array:
	var ch := Chart.new()
	var hard := mode == "hard"
	var hold_min := maxf(0.55, (0.9 if hard else 1.15) * beat)
	var last := -9.0
	var run := {}
	var i := 0
	while i < mel.size() - 1:
		var j := i
		var dir := 0
		while j + 1 < mel.size():
			var st: float = mel[j + 1][2] - mel[j][2]
			var sg := 1 if st > 0 else (-1 if st < 0 else 0)
			if mel[j + 1][0] - mel[j][0] > (0.16 if hard else 0.22) or sg == 0 or absf(st) > 4 or (dir != 0 and sg != dir):
				break
			dir = sg
			j += 1
		if j - i + 1 >= (5 if hard else 4):
			for k in range(i, j + 1):
				run[k] = dir
			i = j + 1
		else:
			i += 1
	var gl := -1
	for idx in mel.size():
		var n = mel[idx]
		var t: float = n[0]
		if run.has(idx):
			if gl < 0 or t - last > 0.3:
				gl = _lane_of(mel, idx, 0, 6)
			else:
				gl = clampi(gl + run[idx], 0, 6)
			if t - last >= 0.06:
				var r := ch.place(t, gl, 2, 0.0, 0.05)
				if r >= 0:
					gl = r
					last = t
			continue
		gl = -1
		if t - last < gap:
			continue
		var lane := _lane_of(mel, idx, 2 if hard else 0, 6)
		var typ := 1 if n[1] >= hold_min else 0
		var dur: float = n[1] * 0.9 if typ == 1 else 0.0
		if ch.place(t, lane, typ, dur, 0.11) >= 0:
			last = t
	if hard:
		var last_b := -9.0
		for idx in acc.size():
			var n = acc[idx]
			if n[0] - last_b < maxf(gap * 2.2, beat * 0.9):
				continue
			if ch.place(n[0], _lane_of(acc, idx, 0, 3), 0, 0.0, 0.11) >= 0:
				last_b = n[0]
	_sort_chart(ch.notes)
	return ch.notes

static func _build_virt(all: Array, beat: float) -> Array:
	var ch := Chart.new()
	var prev_p := -1.0
	var prev_l := 3
	for grp in _groups(all, 0.03):
		grp.sort_custom(func(a, b): return a[2] > b[2])
		var top = grp[0]
		var t: float = top[0]
		var lane := 3
		if prev_p >= 0.0:
			lane = clampi(prev_l + clampi(int(roundf((top[2] - prev_p) / 2.0)), -3, 3), 0, 6)
			if top[2] != prev_p and lane == prev_l:
				lane = clampi(lane + (1 if top[2] > prev_p else -1), 0, 6)
		var r := ch.place(t, lane, 1 if top[1] >= maxf(0.6, beat * 1.4) else 0, top[1] * 0.9, 0.08)
		if r < 0:
			continue
		prev_p = top[2]
		prev_l = r
		for k in range(1, mini(3, grp.size())):
			var l2 := r + (-(k + 1) if r >= 3 else (k + 1))
			ch.place(t, l2, 0, 0.0, 0.08)
	_sort_chart(ch.notes)
	return ch.notes

static func raw_level(chart: Array, dur: float) -> float:
	if chart.is_empty():
		return 0.0
	var ts := []
	var gi := 0
	for c in chart:
		if c[2] != 2:
			ts.append(c[0])
		else:
			if gi % 2 == 0:
				ts.append(c[0])
			gi += 1
	ts.sort()
	var peak := 0
	var j := 0
	for i in ts.size():
		while ts[i] - ts[j] > 4.0:
			j += 1
		peak = maxi(peak, i - j + 1)
	return ts.size() / maxf(30.0, dur) + peak / 4.0 * 0.45

static func to_level(bounds: Dictionary, mode: String, raw: float) -> int:
	var b = bounds.get(mode, null)
	if b == null:
		return {"easy": 1, "hard": 5, "virt": 9}[mode]
	var c := 0
	for x in b.cut:
		if raw >= x:
			c += 1
	return int(b.base) + c

static func finish_levels(item: Dictionary, bounds: Dictionary) -> void:
	item["level"] = {}
	for m in ["easy", "hard", "virt"]:
		item.level[m] = to_level(bounds, m, raw_level(item[m], float(item.duration) - LEAD))
	item["easyN"] = item.easy.size()

static func build(parsed: Dictionary, opts: Dictionary, bounds: Dictionary) -> Dictionary:
	var tracks := []
	for t in parsed.tracks:
		if t.size() > 0:
			tracks.append(t)
	if tracks.is_empty():
		return {"error": "В файле нет нот"}
	var all := []
	for t in tracks:
		for n in t:
			all.append(n.duplicate())
	all.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[2] > b[2]))
	var t0: float = all[0][0]
	for n in all:
		n[0] -= t0
	var beat := clampf(float(parsed.get("beat", 0.5)), 0.2, 1.5)
	var mel := []
	var acc := []
	if tracks.size() > 1:
		var best := 0
		var best_avg := -1.0
		for i in tracks.size():
			var s := 0.0
			for n in tracks[i]:
				s += n[2]
			var av: float = s / tracks[i].size()
			if av > best_avg:
				best_avg = av
				best = i
		mel = tracks[best].duplicate()
		for i in tracks.size():
			if i != best:
				acc.append_array(tracks[i])
		for n in mel:
			n[0] = n[0]
	else:
		for n in all:
			if n[2] >= 60:
				mel.append(n)
			else:
				acc.append(n)
		if mel.size() < all.size() * 0.2:
			mel = all.duplicate()
			acc = []
	# у дорожек тоже вычесть t0
	if tracks.size() > 1:
		mel = mel.map(func(n): return [n[0] - t0, n[1], n[2], n[3]])
		acc = acc.map(func(n): return [n[0] - t0, n[1], n[2], n[3]])
	mel.sort_custom(func(a, b): return a[0] < b[0])
	acc.sort_custom(func(a, b): return a[0] < b[0])
	mel = _groups(mel, 0.03).map(func(g): return g.reduce(func(a, b): return b if b[2] > a[2] else a))
	acc = _groups(acc, 0.03).map(func(g): return g.reduce(func(a, b): return b if b[2] < a[2] else a))
	var end := 0.0
	for n in all:
		end = maxf(end, n[0] + n[1])
	end += LEAD + 2.0
	var dur := maxf(30.0, end - LEAD)
	var item := {"id": opts.id, "title": opts.get("title", parsed.get("title", "")), "composer": opts.get("composer", "Свой уровень"), "custom": true, "duration": snappedf(end, 0.1), "music": []}
	if item.title == "":
		item.title = "Мой уровень"
	for n in all:
		item.music.append([snappedf(n[0] + LEAD, 0.001), snappedf(n[1], 0.001), n[2], n[3] if n[3] else 80])
	for m in [["easy", 1.7, 0.3], ["hard", 4.6, 0.1]]:
		var g: float = m[2]
		var ch := []
		for k in 12:
			ch = _build_mode(mel, acc, beat, m[0], g)
			var w := 0.0
			for c in ch:
				w += 0.5 if c[2] == 2 else 1.0
			if w / dur <= m[1]:
				break
			g *= 1.18
		item[m[0]] = ch
	item["virt"] = _build_virt(all, beat)
	finish_levels(item, bounds)
	return item
