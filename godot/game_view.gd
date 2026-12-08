class_name GameView
extends Control
## Игровое поле: падающие клавиши, ввод (касания и клавиатура), оценка попаданий.

signal finished(stats: Dictionary)

const PERFECT := 0.04   # ±40 мс
const GREAT := 0.08     # ±80 мс
const GOOD := 0.12      # ±120 мс
const CATCH := 0.14

var notes: Array = []          # {t, lane, type, dur, judged, holding, end}
var music: Array = []
var lanes := 7
var fall := 1.1
var latency := 0.0
var key_names: Array = []
var keycodes: Array = []
var sampler: Sampler
var title := ""
var view := "flat"
var fade := "off"
const PA := 2.4

var clock := -0.5
var running := false
var paused := false
var mi := 0
var first := 0
var held: Array = []
var touch_lane := {}
var pending := {}              # touch index -> {note, x0, dt, age}
const SWIPE_PX := 38.0
var pop: Array = []            # {text, t, lane}
var stats := {"p": 0, "gt": 0, "g": 0, "m": 0, "combo": 0, "max_combo": 0, "score": 0, "total": 0}
var track: AudioStream = null  # готовая запись (режим Pianista); null — играем ноты сэмплером
var _player: AudioStreamPlayer
var _track_on := false
var top_y := 190.0
var hs := 1.0
var end_t := 0.0
var _last_us := 0
var lane_flash: Array = []
var fx: Array = []             # вспышки попаданий
var f_serif: Font
var f_serif_i: Font
var f_body: Font
var sbc := {}
var combo_pulse := 0.0

func setup(song: Dictionary, chart: Array, o: Dictionary) -> void:
	lanes = o.lanes
	fall = float(o.fall) if o.has("fall") else 2.2 / float(o.get("speed", 2))
	latency = float(o.latency) / 1000.0
	key_names = o.key_names
	keycodes = o.keycodes
	sampler = o.sampler
	title = o.title
	f_serif = o.get("f_serif", ThemeDB.fallback_font)
	f_serif_i = o.get("f_serif_i", ThemeDB.fallback_font)
	f_body = o.get("f_body", ThemeDB.fallback_font)
	fx.clear()
	view = o.get("view", "flat")
	fade = o.get("fade", "off")
	music = (song.get("music", []) as Array).duplicate()
	track = o.get("track", null)
	_track_on = false
	if _player:
		_player.stop()
	if track:
		if _player == null:
			_player = AudioStreamPlayer.new()
			add_child(_player)
		_player.stream = track
	music.sort_custom(func(a, b): return a[0] < b[0])
	notes.clear()
	for n in chart:
		notes.append({"t": float(n[0]), "lane": int(n[1]), "type": int(n[2]), "dur": float(n[3]), "judged": false, "holding": false})
	notes.sort_custom(func(a, b): return a.t < b.t)
	for ni in range(notes.size()):
		notes[ni].link = -1
		if notes[ni].type == 2:
			for nj in range(ni + 1, mini(ni + 4, notes.size())):
				if notes[nj].t - notes[ni].t > 0.45:
					break
				if notes[nj].type == 2 and absi(notes[nj].lane - notes[ni].lane) == 1:
					notes[ni].link = nj
					break
	# двойные ноты (две клавиши в один момент) — для перемычки в виде «Сцена»
	for ni in range(notes.size()):
		notes[ni].pair = -1
		if ni + 1 < notes.size() and absf(notes[ni + 1].t - notes[ni].t) < 0.02 and notes[ni + 1].lane != notes[ni].lane:
			notes[ni].pair = ni + 1
	held = []
	lane_flash = []
	for l in lanes:
		held.append(0)
		lane_flash.append(0.0)
	stats = {"p": 0, "gt": 0, "g": 0, "m": 0, "combo": 0, "max_combo": 0, "score": 0, "total": notes.size()}
	var last := 0.0
	for n in notes:
		last = maxf(last, n.t + n.dur)
	if music.size():
		last = maxf(last, music[-1][0] + music[-1][1])
	if track:
		last = maxf(last, track.get_length())
	end_t = last + 1.5
	clock = -0.6
	mi = 0
	first = 0
	pop.clear()
	touch_lane.clear()
	pending.clear()
	running = true
	paused = false
	_last_us = Time.get_ticks_usec()

func pause(on: bool) -> void:
	paused = on
	_last_us = Time.get_ticks_usec()
	if _player:
		_player.stream_paused = on
	if on:
		sampler.stop_all()

func _process(_d: float) -> void:
	if not running:
		return
	var now := Time.get_ticks_usec()
	if paused:
		_last_us = now
		queue_redraw()
		return
	clock += (now - _last_us) / 1e6
	_last_us = now
	if track:
		_sync_track()
	var hear := clock + 0.015
	while mi < music.size() and music[mi][0] <= hear:
		sampler.note(int(music[mi][2]), float(music[mi][1]), int(music[mi][3]))
		mi += 1
	var ct := clock - latency
	for i in range(first, notes.size()):
		var n = notes[i]
		if n.t > ct + CATCH + 0.05:
			break
		if n.judged:
			if n.holding:
				var end: float = n.t + n.dur
				if ct >= end:
					n.holding = false
					_add_score(40)
				elif held[n.lane] <= 0 and ct < end - 0.15:
					n.holding = false
					_break()
			continue
		if n.type == 2 and ct >= n.t - 0.03 and held[n.lane] > 0:
			_hit(n, 0.0)
		elif n.get("claimed", false) and ct < n.t + 0.45:
			pass
		elif ct > n.t + GOOD:
			n.judged = true
			stats.m += 1
			_break()
			pop.append({"text": "Промах", "t": 0.0, "lane": n.lane, "p": false, "miss": true})
	while first < notes.size() and notes[first].judged and not notes[first].holding:
		first += 1
	for pi in pending.keys():
		pending[pi].age += get_process_delta_time()
		if pending[pi].age > 0.4:
			_resolve_pending(pi, false)
	for l in lanes:
		lane_flash[l] = maxf(0.0, lane_flash[l] - get_process_delta_time() * 4.0)
	for p in pop:
		p.t += get_process_delta_time()
	for f in fx:
		f.t += get_process_delta_time()
	fx = fx.filter(func(f): return f.t < 0.55)
	combo_pulse = fmod(combo_pulse + get_process_delta_time() * 6.0, TAU)
	pop = pop.filter(func(p): return p.t < 0.6)
	if clock > end_t:
		running = false
		finished.emit(stats)
	queue_redraw()

## Часы игры подстраиваются под позицию воспроизведения записи (с поправкой на задержку вывода).
func _sync_track() -> void:
	if not _track_on:
		if clock >= 0.0:
			_player.play()
			_track_on = true
		return
	if not _player.playing or _player.stream_paused:
		return
	var pos := _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var drift := pos - clock
	if absf(drift) > 0.15:
		clock = pos
	elif absf(drift) > 0.004:
		clock += drift * 0.12

func _break() -> void:
	stats.combo = 0

func _add_score(v: int) -> void:
	stats.score += int(v * (1.0 + minf(stats.combo, 100) / 50.0))

func _hit(n: Dictionary, dt: float) -> void:
	n.judged = true
	n.holding = n.type == 1
	var perfect := absf(dt) <= PERFECT
	var great := not perfect and absf(dt) <= GREAT
	if perfect:
		stats.p += 1
	elif great:
		stats.gt += 1
	else:
		stats.g += 1
	stats.combo += 1
	stats.max_combo = maxi(stats.max_combo, stats.combo)
	_add_score(100 if perfect else (80 if great else 60))
	lane_flash[n.lane] = 1.0
	fx.append({"lane": n.lane, "t": 0.0, "p": perfect})
	pop.append({"text": "Идеально" if perfect else ("Отлично" if great else "Хорошо"), "t": 0.0, "lane": n.lane, "p": perfect or great})

func press(lane: int, idx := -99, px := 0.0) -> void:
	if not running or paused or lane < 0 or lane >= lanes:
		return
	held[lane] += 1
	lane_flash[lane] = maxf(lane_flash[lane], 0.5)
	var ct := clock - latency
	var best = null
	var bd := 9.0
	for i in range(first, notes.size()):
		var n = notes[i]
		if n.t > ct + CATCH + 0.02:
			break
		if n.judged or (n.lane != lane and not (n.type == 5 and n.lane + 1 == lane)):
			continue
		if n.get("claimed", false):
			continue
		var d := absf(n.t - ct)
		var w := CATCH if n.type == 2 else GOOD
		if d <= w and d < bd:
			bd = d
			best = n
	if best:
		if (best.type == 3 or best.type == 4) and idx != -99:
			best.claimed = true
			pending[idx] = {"note": best, "x0": px, "dt": ct - best.t, "age": 0.0}
		elif best.type == 3 or best.type == 4:
			_hit(best, 0.1)
		else:
			_hit(best, ct - best.t)

func _resolve_pending(idx: int, swiped: bool) -> void:
	if not pending.has(idx):
		return
	var pn: Dictionary = pending[idx]
	pending.erase(idx)
	var n: Dictionary = pn.note
	if n.judged:
		return
	_hit(n, float(pn.dt) if swiped else 0.1)

func release(lane: int) -> void:
	if lane >= 0 and lane < lanes:
		held[lane] = maxi(0, held[lane] - 1)

func _lane_at(x: float) -> int:
	return clampi(int(x / (size.x / lanes)), 0, lanes - 1)

func _input(e: InputEvent) -> void:
	if not running:
		return
	if e is InputEventKey and not e.echo:
		var li := keycodes.find(e.physical_keycode)
		if li >= 0:
			if e.pressed:
				press(li)
			else:
				release(li)
	elif e is InputEventScreenTouch:
		var pos: Vector2 = get_local_from_screen(e.position)
		if e.pressed:
			var l := _lane_at(pos.x)
			touch_lane[e.index] = l
			press(l, e.index, pos.x)
		elif touch_lane.has(e.index):
			_resolve_pending(e.index, false)
			release(touch_lane[e.index])
			touch_lane.erase(e.index)
	elif e is InputEventScreenDrag:
		if pending.has(e.index):
			var pn: Dictionary = pending[e.index]
			var dx := get_local_from_screen(e.position).x - float(pn.x0)
			var want := 1.0 if pn.note.type == 3 else -1.0
			if dx * want >= SWIPE_PX:
				_resolve_pending(e.index, true)
		elif touch_lane.has(e.index):
			var l := _lane_at(get_local_from_screen(e.position).x)
			if l != touch_lane[e.index]:
				release(touch_lane[e.index])
				touch_lane[e.index] = l
				press(l)

func get_local_from_screen(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p

func _fade_a(dt: float) -> float:
	if fade == "off":
		return 1.0
	var f := dt / fall
	if fade == "mid":
		return clampf((0.72 - f) / 0.1, 0.0, 1.0) * clampf((f - 0.18) / 0.1, 0.0, 1.0)
	return clampf((f - 0.38) / 0.14, 0.0, 1.0)

## Перспектива: единственная точка схода вверху экрана, клавиши вылетают из неё и растут
func _proj(dt: float, bar: float) -> Vector3:   # x = масштаб, y = экранная y, z = dt/fall
	var hy := size.y * 0.025
	var z := dt / fall
	if z <= 0.0:
		return Vector3(1.0, bar - dt * (bar - hy) / fall, z)
	var s := maxf(0.0, 1.0 - z) / (1.0 + PA * z)
	return Vector3(s, hy + (bar - hy) * s, z)

func _trap(lane: int, y0: float, y1: float, fw: float, pad: float, bar: float, col: Color) -> void:
	var hy := size.y * 0.025
	var lw := size.x / lanes
	var cx := size.x / 2.0
	var s0 := maxf(0.0005, (y0 - hy) / (bar - hy))
	var s1 := maxf(0.0005, (y1 - hy) / (bar - hy))
	var half := (lw / 2.0 - pad) * fw
	var xc := lane * lw + lw / 2.0 - cx
	var pts := PackedVector2Array([Vector2(cx + (xc - half) * s1, y1), Vector2(cx + (xc + half) * s1, y1), Vector2(cx + (xc + half) * s0, y0), Vector2(cx + (xc - half) * s0, y0)])
	draw_colored_polygon(pts, col)
	draw_polyline(PackedVector2Array([pts[3], pts[0], pts[1], pts[2], pts[3]]), Color(0.91, 0.75, 0.45, col.a * 0.9), 2.0)

func _draw_persp(bar: float) -> void:
	var W := size.x
	var lw := W / lanes
	var cx := W / 2.0
	var ct := clock - latency
	var kh := 46.0
	var p1 := _proj(fall * 0.999, bar)
	for l in range(lanes + 1):
		var bx := l * lw
		var tp := Vector2(cx + (bx - cx) * p1.x, maxf(p1.y, top_y + 10.0))
		var tx := bx + (tp.x - bx) * (bar - tp.y) / maxf(bar - p1.y, 1.0)
		var d := Vector2(tx - bx, tp.y - bar).normalized().orthogonal() * 0.8
		var A := Vector2(tx, tp.y)
		var B := Vector2(bx, bar)
		var gc := Color(0.91, 0.75, 0.45)
		draw_polygon(PackedVector2Array([A - d, A + d, B + d, B - d]), PackedColorArray([Color(gc, 0.0), Color(gc, 0.0), Color(gc, 0.45), Color(gc, 0.45)]))
	draw_line(Vector2(0, bar), Vector2(W, bar), Color(0.91, 0.75, 0.45, 0.35), 1.0)
	for i in range(first, notes.size()):
		var n = notes[i]
		var dt: float = n.t - ct
		if dt > fall:
			break
		var P := _proj(dt, bar)
		var fa := 1.0 if n.holding else _fade_a(dt)
		var col := Color(0.85, 0.93, 0.87) if n.type == 2 else Color(0.97, 0.92, 0.81)
		if n.type == 1 and n.dur > 0.0:
			var T := _proj(dt + n.dur, bar)
			var head := Vector3(1.0, bar, 0.0) if n.holding else P
			var hw1: float = (lw - 16.0) * 0.32 * head.x
			var hw2: float = (lw - 16.0) * 0.32 * T.x
			var xh: float = cx + (n.lane * lw + lw / 2.0 - cx) * head.x
			var xt: float = cx + (n.lane * lw + lw / 2.0 - cx) * T.x
			draw_colored_polygon(PackedVector2Array([Vector2(xh - hw1, head.y), Vector2(xh + hw1, head.y), Vector2(xt + hw2, T.y), Vector2(xt - hw2, T.y)]), Color(0.91, 0.75, 0.45, 0.55 if n.holding else maxf(fa, 0.6) * 0.34))
			if n.judged and not n.holding:
				continue
			if not n.holding:
				_trap(n.lane, P.y, P.y - kh * P.x, 8.0, 1.0, bar, Color(0.97, 0.92, 0.81, fa))
			continue
		if n.judged:
			continue
		if fa <= 0.01:
			continue
		if n.type == 5:
			var wc := Color(0.94, 0.81, 0.53, fa)
			_trap(n.lane, P.y, P.y - kh * P.x, 8.0, 1.0, bar, wc)
			_trap(n.lane + 1, P.y, P.y - kh * P.x, 8.0, 1.0, bar, wc)
			continue
		if n.type == 3 or n.type == 4:
			col = Color(0.98, 0.86, 0.55)
		_trap(n.lane, P.y, P.y - kh * P.x * (0.7 if n.type == 2 else 1.0), 8.0, 0.84 if n.type == 2 else 1.0, bar, Color(col, fa))

## Вид «Сцена» (в духе Pianista, но свой рисунок): дорожек не видно, клавиши летят из глубины сцены
## по перспективе; двойные соединены золотой перемычкой, глиссандо — светящейся цепочкой, удержание — лента.
func _sx(lane: float, s: float) -> float:
	var lw := size.x / lanes
	var cx := size.x / 2.0
	return cx + (lane * lw + lw / 2.0 - cx) * s

func _pill(xc: float, y: float, hw: float, hh: float, col: Color, glow: float) -> void:
	if glow > 0.0:
		draw_rect(Rect2(xc - hw - 6.0, y - hh - 6.0, hw * 2.0 + 12.0, hh * 2.0 + 12.0), Color(1.0, 0.82, 0.45, glow * 0.18))
	var r := minf(hh, hw)
	var pts := PackedVector2Array()
	for k in 9:
		var a := PI / 2.0 + PI * k / 8.0
		pts.append(Vector2(xc - hw + r + cos(a) * r, y + sin(a) * r * -1.0))
	for k in 9:
		var a := -PI / 2.0 + PI * k / 8.0
		pts.append(Vector2(xc + hw - r + cos(a) * r, y - sin(a) * r))
	draw_colored_polygon(pts, col)
	draw_line(Vector2(xc - hw + r, y - hh + 1.5), Vector2(xc + hw - r, y - hh + 1.5), Color(1, 1, 1, col.a * 0.7), 2.0)

func _draw_stage(bar: float) -> void:
	var W := size.x
	var H := size.y
	var ct := clock - latency
	var lw := W / lanes
	var hy := size.y * 0.025
	var gold := Color(0.91, 0.75, 0.45)
	# пол сцены: трапеция от точки схода к линии попадания, тёмная вдали и тёплая у линии
	var far := _proj(fall * 0.999, bar)
	var fy := maxf(far.y, top_y + 6.0)
	var fs := (fy - hy) / (bar - hy)
	draw_polygon(PackedVector2Array([Vector2(W / 2.0 - W / 2.0 * fs, fy), Vector2(W / 2.0 + W / 2.0 * fs, fy), Vector2(W, bar), Vector2(0, bar)]),
		PackedColorArray([Color(gold, 0.0), Color(gold, 0.0), Color(gold, 0.13), Color(gold, 0.13)]))
	# поперечные «доли» уходят вдаль — ощущение движения без линий дорожек
	var beat := 0.5
	var ph := fmod(ct, beat)
	var q := 0
	while q < 12:
		var dt := beat * (q + 1) - ph
		if dt > fall:
			break
		var P := _proj(dt, bar)
		if P.y > fy:
			draw_line(Vector2(W / 2.0 - W / 2.0 * P.x, P.y), Vector2(W / 2.0 + W / 2.0 * P.x, P.y), Color(gold, 0.06 * P.x), 1.0)
		q += 1
	# ленты удержаний и связи (под клавишами)
	for i in range(first, notes.size()):
		var n = notes[i]
		var dt: float = n.t - ct
		if dt > fall:
			break
		var P := _proj(maxf(dt, 0.0) if n.holding else dt, bar)
		var fa := 1.0 if n.holding else _fade_a(dt)
		if n.type == 1 and n.dur > 0.0:
			var T := _proj(minf(dt + n.dur, fall * 0.999), bar)
			var w0: float = lw * 0.34 * P.x
			var w1: float = lw * 0.34 * T.x
			var x0 := _sx(n.lane, P.x)
			var x1 := _sx(n.lane, T.x)
			var ha := 0.55 if n.holding else 0.3 * fa
			draw_polygon(PackedVector2Array([Vector2(x0 - w0, P.y), Vector2(x0 + w0, P.y), Vector2(x1 + w1, T.y), Vector2(x1 - w1, T.y)]),
				PackedColorArray([Color(1, 0.88, 0.6, ha), Color(1, 0.88, 0.6, ha), Color(1, 0.88, 0.6, ha * 0.2), Color(1, 0.88, 0.6, ha * 0.2)]))
		if n.judged:
			continue
		if n.pair >= 0 and not notes[n.pair].judged:
			var xa := _sx(n.lane, P.x)
			var xb := _sx(notes[n.pair].lane, P.x)
			draw_line(Vector2(xa, P.y), Vector2(xb, P.y), Color(gold, 0.55 * fa), maxf(2.0, 6.0 * P.x))
		if n.type == 2 and n.link >= 0 and not notes[n.link].judged:
			var m = notes[n.link]
			var Q := _proj(m.t - ct, bar)
			draw_line(Vector2(_sx(n.lane, P.x), P.y), Vector2(_sx(m.lane, Q.x), Q.y), Color(1.0, 0.9, 0.6, 0.6 * fa), maxf(3.0, 9.0 * P.x))
	# клавиши
	for i in range(first, notes.size()):
		var n = notes[i]
		var dt: float = n.t - ct
		if dt > fall:
			break
		if n.judged and not n.holding:
			continue
		var fa := 1.0 if n.holding else _fade_a(dt)
		if fa <= 0.02:
			continue
		var P := Vector3(1.0, bar, 0.0) if n.holding else _proj(dt, bar)
		if P.y < fy - 2.0:
			continue
		var xc := _sx(n.lane, P.x)
		var hw: float = lw * 0.42 * P.x
		var hh: float = maxf(4.0, 22.0 * P.x)
		if n.type == 2:
			# глиссандо: ромб-«искра»
			var rr: float = maxf(5.0, 24.0 * P.x)
			draw_colored_polygon(PackedVector2Array([Vector2(xc, P.y - rr), Vector2(xc + rr * 1.3, P.y), Vector2(xc, P.y + rr), Vector2(xc - rr * 1.3, P.y)]), Color(1.0, 0.88, 0.55, fa))
			draw_circle(Vector2(xc, P.y), rr * 0.35, Color(1, 1, 1, fa * 0.9))
			continue
		var col := Color(0.97, 0.92, 0.81, fa)
		if n.pair >= 0 or (i > 0 and notes[i - 1].get("pair", -1) == i):
			col = Color(0.98, 0.84, 0.5, fa)   # двойные — золотые
		if n.type == 3 or n.type == 4 or n.type == 5:
			col = Color(0.98, 0.86, 0.55, fa)
		_pill(xc, P.y, hw, hh, col, fa if n.type == 1 else 0.0)
	# метки позиций на линии попадания (вместо линий дорожек)
	for l in lanes:
		draw_line(Vector2(l * lw + lw * 0.2, bar + 10.0), Vector2(l * lw + lw * 0.8, bar + 10.0), Color(gold, 0.18 + lane_flash[l] * 0.6), 3.0)

func _sb(a: float, gliss: bool) -> StyleBoxFlat:
	var k := "%d%s" % [int(a * 8.0), gliss]
	if sbc.has(k):
		return sbc[k]
	var sb := StyleBoxFlat.new()
	var base := Color("ffdf8a") if gliss else Color("f7eccf")
	sb.bg_color = Color(base, a)
	sb.set_corner_radius_all(15)
	sb.border_width_bottom = 4
	sb.border_color = Color(0.59, 0.43, 0.16, 0.5 * a)
	sb.shadow_color = Color(1.0, 0.82, 0.4, (0.85 if gliss else 0.5) * a)
	sb.shadow_size = 20 if gliss else 12
	sbc[k] = sb
	return sb

func _sbw(a: float) -> StyleBoxFlat:
	var k := "w%d" % int(a * 8.0)
	if sbc.has(k):
		return sbc[k]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f0cf86", a)
	sb.set_corner_radius_all(15)
	sb.border_width_bottom = 4
	sb.border_color = Color(0.5, 0.33, 0.08, 0.6 * a)
	sb.shadow_color = Color(1.0, 0.82, 0.4, 0.65 * a)
	sb.shadow_size = 16
	sbc[k] = sb
	return sb

func _draw_fx(bar: float) -> void:
	var lw := size.x / lanes
	for f in fx:
		var u: float = f.t / 0.55
		var c := Vector2(f.lane * lw + lw / 2.0, bar)
		var col := Color(1.0, 0.89, 0.64, (1.0 - u))
		draw_arc(c, 14.0 + u * (95.0 if f.p else 70.0), 0, TAU, 40, col, 4.0 * (1.0 - u) + 1.0)
		draw_arc(c, 6.0 + u * 45.0, 0, TAU, 28, Color(1, 1, 1, (1.0 - u) * 0.8), 2.0)
		for k in 7:
			var ang: float = k * TAU / 7.0 + float(f.lane)
			var d1 := 20.0 + u * 80.0
			draw_line(c + Vector2(cos(ang), sin(ang)) * d1, c + Vector2(cos(ang), sin(ang)) * (d1 + 12.0 * (1.0 - u)), Color(1.0, 0.85, 0.5, 1.0 - u), 3.0)

func _draw() -> void:
	var W := size.x
	var H := size.y
	hs = clampf(H / 1000.0, 0.6, 1.0)   # шапка ужимается на низких (горизонтальных) экранах
	top_y = 190.0 * hs
	var lw := W / lanes
	var bar := H * 0.88
	var gold := Color(0.91, 0.75, 0.45)
	for l in lanes:
		var a: float = lane_flash[l] * 0.22 + (0.10 if held[l] > 0 else 0.0)
		if a > 0:
			draw_polygon(PackedVector2Array([Vector2(l * lw, bar), Vector2(l * lw + lw, bar), Vector2(l * lw + lw, bar - 520), Vector2(l * lw, bar - 520)]), PackedColorArray([Color(1, 0.84, 0.5, a), Color(1, 0.84, 0.5, a), Color(1, 0.84, 0.5, 0), Color(1, 0.84, 0.5, 0)]))
		if l > 0 and view == "flat":
			draw_polygon(PackedVector2Array([Vector2(l * lw - 0.7, top_y), Vector2(l * lw + 0.7, top_y), Vector2(l * lw + 0.7, bar), Vector2(l * lw - 0.7, bar)]), PackedColorArray([Color(gold, 0.0), Color(gold, 0.0), Color(gold, 0.3), Color(gold, 0.3)]))
	var ct := clock - latency
	var font := f_serif_i
	if view == "persp":
		_draw_persp(bar)
	elif view == "stage":
		_draw_stage(bar)
	if view == "flat":
		for i in range(first, notes.size()):
			var n0 = notes[i]
			var d0: float = n0.t - ct
			if d0 > fall:
				break
			if n0.type != 2 or n0.link < 0 or n0.judged and n0.t - ct < -0.05:
				continue
			var n1 = notes[n0.link]
			var y0: float = bar * (1.0 - d0 / fall)
			var y1: float = bar * (1.0 - (n1.t - ct) / fall)
			var a0: float = clampf((y0 - (top_y - 70.0)) / 80.0, 0.0, 1.0) * _fade_a(d0)
			draw_line(Vector2(n0.lane * lw + lw / 2.0, y0), Vector2(n1.lane * lw + lw / 2.0, y1), Color(1.0, 0.9, 0.6, 0.55 * a0), 6.0)
	for i in range(first, notes.size() if view == "flat" else first):
		var n = notes[i]
		var dt: float = n.t - ct
		if dt > fall:
			break
		var y: float = bar * (1.0 - dt / fall)
		var fa := 1.0 if n.holding else _fade_a(dt)
		fa *= clampf((y - (top_y - 70.0)) / 80.0, 0.0, 1.0) if not n.holding else 1.0
		var x: float = n.lane * lw + 8.0
		var w: float = lw - 16.0
		if n.type == 1 and n.dur > 0.0:
			var ty: float = bar * (1.0 - (dt + n.dur) / fall)
			var top := maxf(ty, top_y)
			var bot := minf(y, bar)
			if bot > top:
				var ha := 0.6 if n.judged else 0.42
				draw_polygon(PackedVector2Array([Vector2(x + 12, top), Vector2(x + w - 12, top), Vector2(x + w - 12, bot), Vector2(x + 12, bot)]), PackedColorArray([Color(1, 0.93, 0.75, 0.0), Color(1, 0.93, 0.75, 0.0), Color(1, 0.93, 0.75, ha), Color(1, 0.93, 0.75, ha)]))
		if n.judged and not n.holding:
			continue
		if fa <= 0.02:
			continue
		var yy := minf(y, bar) if n.holding else y
		if n.type == 5:
			draw_style_box(_sbw(fa), Rect2(x + 2, yy - 26, w + lw - 4, 52))
			draw_arc(Vector2(x + lw, yy), 9.0, 0, TAU, 20, Color(0.45, 0.3, 0.08, fa * 0.7), 2.5)
			continue
		draw_style_box(_sb(fa, n.type == 2), Rect2(x + 2, yy - 26, w - 4, 52))
		if n.type == 3 or n.type == 4:
			var dr := 1.0 if n.type == 3 else -1.0
			var cxn := x + w / 2.0
			var ac := Color(0.45, 0.3, 0.08, fa * 0.9)
			for q in 3:
				var ox := cxn + dr * (q - 1) * 16.0
				draw_polyline(PackedVector2Array([Vector2(ox - dr * 7.0, yy - 11), Vector2(ox + dr * 5.0, yy), Vector2(ox - dr * 7.0, yy + 11)]), ac, 3.5)
	# сцена под линией и золотые кольца-цели
	draw_polygon(PackedVector2Array([Vector2(0, bar), Vector2(W, bar), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color(gold, 0.16), Color(gold, 0.16), Color(gold, 0.0), Color(gold, 0.0)]))
	for l in lanes:
		var rc := Vector2(l * lw + lw / 2.0, bar + (H - bar) * 0.42)
		var ra: float = 0.35 + lane_flash[l] * 0.65
		draw_arc(rc, 22.0, 0, TAU, 32, Color(gold, ra), 2.5)
		draw_circle(rc, 6.0 + lane_flash[l] * 6.0, Color(1.0, 0.89, 0.64, ra))
	# линия попадания: золотое свечение
	draw_line(Vector2(0, bar), Vector2(W, bar), Color(gold, 0.25), 12.0)
	draw_line(Vector2(0, bar), Vector2(W, bar), Color(1.0, 0.89, 0.64, 0.95), 3.0)
	_draw_fx(bar)
	for p in pop:
		var a: float = 1.0 - p.t / 0.6
		var col := Color(1, 0.89, 0.64, a) if p.p else Color(0.9, 0.85, 0.75, a)
		if p.get("miss", false):
			col = Color(0.75, 0.45, 0.4, a)
		draw_string(f_serif_i, Vector2(p.lane * lw + lw / 2.0 - 150.0, bar - 80 - p.t * 70.0), p.text, HORIZONTAL_ALIGNMENT_CENTER, 300, 38 if p.p else 30, col)
	# шапка
	draw_string(f_serif, Vector2(0, 78.0 * hs), _fmt(stats.score), HORIZONTAL_ALIGNMENT_CENTER, W, int(68 * hs), Color("fff2d0"))
	draw_string(f_body, Vector2(0, 108.0 * hs), "С Ч Ё Т", HORIZONTAL_ALIGNMENT_CENTER, W, maxi(11, int(14 * hs)), Color(0.7, 0.6, 0.39))
	if stats.combo > 1:
		var cs := int((44 + 5.0 * sin(combo_pulse)) * hs)
		draw_string(f_serif_i, Vector2(W - 190, 80.0 * hs), "×%d" % stats.combo, HORIZONTAL_ALIGNMENT_RIGHT, 170, cs, Color(1.0, 0.89, 0.64))
	draw_string(f_serif_i, Vector2(0, 148.0 * hs), title, HORIZONTAL_ALIGNMENT_CENTER, W, int(28 * hs), Color(0.91, 0.83, 0.63))
	draw_rect(Rect2(26, 168.0 * hs, W - 52, 3), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(26, 168.0 * hs, (W - 52) * clampf(clock / maxf(end_t, 1.0), 0.0, 1.0), 3), gold)

func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += " "
		out += s[i]
	return out
