class_name GameView
extends Control
## Игровое поле новой механики (2.3.0). Ноты стоят на сетке из 11 позиций; LaneLayout переводит позицию
## в клавиши (4 / 6 / 11). Нота между двумя клавишами рисуется на стыке и засчитывается любой из них,
## при подлёте подсвечивает обе. Удержания, глиссандо (точки, которые проводят пальцем или держат клавишу),
## клавиатура, геймпад (действия InputConfig) и касания с переходом пальца между колонками.

signal finished(stats: Dictionary)
signal failed
var lives := -1          # допустимых промахов (-1 — без ограничения); на следующем игра начинается заново
var misses_left := -1

const PERFECT := 0.04   # ±40 мс
const GREAT := 0.08     # ±80 мс
const GOOD := 0.12      # ±120 мс
const CATCH := 0.14
const PA := 2.4

const GOLD := Color("d9a441")
const IVORY := Color("efe8d2")
const BETWEEN := Color(0.66, 0.86, 1.0)
const SLIDE_C := Color(0.86, 0.24, 0.22)   # красные клавиши свайпа, склеенные в полосу

enum St { PENDING, HOLDING, DONE }

var notes: Array = []          # {t, end, kind, pos, keys, between, state}
var music: Array = []
var lanes := 6                 # клавиш
var layout: LaneLayout
var fall := 1.2
var latency := 0.0
var sampler: Sampler
var title := ""
var view := "stage"
var fade := "off"

var clock := -0.6
var running := false
var paused := false
var mi := 0
var first := 0
var held := PackedInt32Array()
var touch_lane := {}
var pop: Array = []            # {text, t, x, p, miss}
var fx: Array = []             # {x, t, p}
var lane_flash := PackedFloat32Array()
var stats := {}
var track: AudioStream = null
var _player: AudioStreamPlayer
var _track_on := false
var top_y := 190.0
var hs := 1.0
var end_t := 0.0
var _last_us := 0
var f_serif: Font
var f_serif_i: Font
var f_body: Font
var combo_pulse := 0.0
var key_labels := PackedStringArray()
var debug := false
var exact := false             # настоящая карта Pianista: ноты не прореживаются
var debug_map: Array = []     # для сетки отладки: позиция 0..10 -> Slot

func setup(song: Dictionary, chart: Array, o: Dictionary) -> void:
	lives = int(o.get("lives", -1))
	misses_left = lives
	lanes = int(o.get("lanes", 6))
	layout = LaneLayout.new(lanes, int(o.get("rule", LaneLayout.Rule.TABLE)))
	layout.tolerance = float(o.get("tolerance", 0.2))
	fall = float(o.get("fall", 1.2))
	latency = float(o.get("latency", 0)) / 1000.0
	sampler = o.sampler
	title = str(o.get("title", ""))
	f_serif = o.get("f_serif", ThemeDB.fallback_font)
	f_serif_i = o.get("f_serif_i", ThemeDB.fallback_font)
	f_body = o.get("f_body", ThemeDB.fallback_font)
	view = "persp"   # единственный вид: лучи из точки вверху по центру
	debug = bool(o.get("debug", false))
	debug_map.clear()
	for g in Core.GRID:
		debug_map.append(layout.map_lane(g))
	fade = str(o.get("fade", "off"))
	music = (song.get("music", []) as Array).duplicate()
	music.sort_custom(func(a, b): return a[0] < b[0])
	track = o.get("track", null)
	_track_on = false
	if _player:
		_player.stop()
	if track:
		if _player == null:
			_player = AudioStreamPlayer.new()
			add_child(_player)
		_player.stream = track
	key_labels.clear()
	for i in lanes:
		key_labels.append(InputConfig.label(lanes, i).split(" / ")[0])
	notes.clear()
	var srt: Array = chart.duplicate()
	srt.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for n in srt:
		var s := layout.map_lane(int(n[1]))
		if s.dropped:
			continue
		var t := float(n[0])
		var kind := int(n[2])
		notes.append({"t": t, "end": t + (float(n[3]) if kind == Core.HOLD else 0.0), "kind": kind, "pos": s.visual_slot,
			"keys": s.accept_lanes, "between": s.between, "state": St.PENDING, "ak": -1})
	exact = bool(o.get("exact", false))
	if exact:
		_assign_exact()
	else:
		_fit_keys()
	held.resize(lanes)
	held.fill(0)
	lane_flash.resize(lanes)
	lane_flash.fill(0.0)
	stats = {"p": 0, "gt": 0, "g": 0, "m": 0, "combo": 0, "max_combo": 0, "score": 0, "total": notes.size(),
		"between": 0, "between_hit": 0, "slides": 0, "slide_hit": 0, "hold_ok": 0}
	var last := 0.0
	for n in notes:
		last = maxf(last, n.end)
		if n.between:
			stats.between += 1
		if n.kind == Core.SLIDE:
			stats.slides += 1
	if music.size():
		last = maxf(last, music[-1][0] + music[-1][1])
	if track:
		last = maxf(last, track.get_length())
	end_t = last + 1.5
	clock = -0.6
	mi = 0
	first = 0
	pop.clear()
	fx.clear()
	touch_lane.clear()
	running = true
	paused = false
	_last_us = Time.get_ticks_usec()

## При 4 клавишах несколько позиций сетки сходятся в одну клавишу. Оставляем только ноты, которые
## можно сыграть: в аккорде у каждой ноты своя клавиша, на клавише, занятой удержанием, нет нот.
## ak — клавиша, которую выбрала раскладка (для подсказок и автоигры; игроку засчитываются все keys).
func _fit_keys() -> void:
	var busy := PackedFloat32Array()
	busy.resize(lanes)
	busy.fill(-1.0)
	var last_tap := PackedFloat32Array()
	last_tap.resize(lanes)
	last_tap.fill(-9.0)
	var out: Array = []
	var i := 0
	while i < notes.size():
		var j := i
		while j < notes.size() and notes[j].t - notes[i].t < 0.02:
			j += 1
		var group: Array = notes.slice(i, j)
		# сначала ноты с одной клавишей, потом между клавишами
		group.sort_custom(func(a, b): return a.keys.size() < b.keys.size())
		var used := {}
		for n in group:
			var t: float = n.t
			var pick := -1
			var bestgap := -1.0
			for k in n.keys:
				if used.has(k) or busy[k] > t - 0.03:
					continue
				var gap: float = t - last_tap[k]
				if n.kind != Core.SLIDE and gap < 0.09:
					continue
				if gap > bestgap:
					bestgap = gap
					pick = k
			if pick < 0:
				continue
			n.ak = pick
			used[pick] = true
			if n.kind == Core.HOLD and n.end > t:
				busy[pick] = n.end
			if n.kind != Core.SLIDE:
				last_tap[pick] = t
			out.append(n)
		i = j
	out.sort_custom(func(a, b): return a.t < b.t)
	notes = out

## Рисунок Pianista сохраняется целиком: ни одна нота не убирается. Ключ ak — клавиша для подсказок и автоигры:
## у одновременных нот разные клавиши, если есть выбор.
func _assign_exact() -> void:
	var i := 0
	while i < notes.size():
		var j := i
		while j < notes.size() and notes[j].t - notes[i].t < 0.02:
			j += 1
		var group: Array = notes.slice(i, j)
		group.sort_custom(func(a, b): return a.keys.size() < b.keys.size())
		var used := {}
		for n in group:
			var pick: int = n.keys[0]
			for k in n.keys:
				if not used.has(k):
					pick = k
					break
			n.ak = pick
			used[pick] = true
		i = j

func pause(on: bool) -> void:
	paused = on
	_last_us = Time.get_ticks_usec()
	if _player:
		_player.stream_paused = on
	if on and sampler:
		sampler.stop_all()

# ---------- время ----------
func _process(dt: float) -> void:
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
		if sampler:
			sampler.note(int(music[mi][2]), float(music[mi][1]), int(music[mi][3]))
		mi += 1
	_judge_time(clock - latency)
	for l in lanes:
		lane_flash[l] = maxf(0.0, lane_flash[l] - dt * 4.0)
	for p in pop:
		p.t += dt
	for f in fx:
		f.t += dt
	fx = fx.filter(func(f): return f.t < 0.55)
	pop = pop.filter(func(p): return p.t < 0.6)
	combo_pulse = fmod(combo_pulse + dt * 6.0, TAU)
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

# ---------- оценка ----------
func _any_held(n: Dictionary) -> bool:
	for k in n.keys:
		if held[k] > 0:
			return true
	return false

func _judge_time(ct: float) -> void:
	for i in range(first, notes.size()):
		var n: Dictionary = notes[i]
		if n.t > ct + CATCH + 0.05:
			break
		if n.state == St.HOLDING:
			if ct >= n.end:
				n.state = St.DONE
				stats.hold_ok += 1
				_add_score(40)
			elif not _any_held(n) and ct < n.end - 0.15:
				n.state = St.DONE
				_break()
			continue
		if n.state != St.PENDING:
			continue
		if n.kind == Core.SLIDE:
			# глиссандо: палец проходит через точку — достаточно держать или нажать её клавишу рядом с моментом
			if absf(n.t - ct) <= GOOD and _any_held(n):
				stats.slide_hit += 1
				_hit(i, minf(absf(n.t - ct), GREAT))
			elif ct > n.t + GOOD:
				_miss(i)
		elif ct > n.t + GOOD:
			_miss(i)
	while first < notes.size() and notes[first].state == St.DONE:
		first += 1

func _miss(i: int) -> void:
	var n: Dictionary = notes[i]
	n.state = St.DONE
	n["missed"] = true
	stats.m += 1
	_break()
	if lives >= 0:
		if misses_left <= 0:
			running = false
			failed.emit()
			return
		misses_left -= 1
	pop.append({"text": "Промах", "t": 0.0, "x": n.pos, "p": false, "miss": true})

func _break() -> void:
	stats.combo = 0

func _add_score(v: int) -> void:
	stats.score += int(v * (1.0 + minf(stats.combo, 100) / 50.0))

func _hit(i: int, dt: float) -> void:
	var n: Dictionary = notes[i]
	n.state = St.HOLDING if n.kind == Core.HOLD and n.end > n.t else St.DONE
	var perfect := absf(dt) <= PERFECT
	var great := not perfect and absf(dt) <= GREAT
	if perfect:
		stats.p += 1
	elif great:
		stats.gt += 1
	else:
		stats.g += 1
	if n.between:
		stats.between_hit += 1
	stats.combo += 1
	stats.max_combo = maxi(stats.max_combo, stats.combo)
	_add_score(100 if perfect else (80 if great else 60))
	for k in n.keys:
		lane_flash[k] = 1.0
	if n.kind != Core.SLIDE:
		fx.append({"x": n.pos, "t": 0.0, "p": perfect})
		pop.append({"text": "Идеально" if perfect else ("Отлично" if great else "Хорошо"), "t": 0.0, "x": n.pos, "p": perfect or great})

## Нажатие клавиши: самая ранняя ожидающая нота в окне, которую эта клавиша может сыграть
## (нота между клавишами — любой из двух соседних).
func press(key: int) -> void:
	if not running or paused or key < 0 or key >= lanes:
		return
	held[key] += 1
	lane_flash[key] = maxf(lane_flash[key], 0.5)
	var ct := clock - latency
	var cands: Array = []
	var tmin := 9.0
	for i in range(first, notes.size()):
		var n: Dictionary = notes[i]
		if n.t > ct + CATCH + 0.02:
			break
		if n.state != St.PENDING or n.kind == Core.SLIDE or not (n.keys as PackedInt32Array).has(key):
			continue
		var d := absf(n.t - ct)
		if d <= CATCH:
			cands.append(i)
			tmin = minf(tmin, d)
	# ближайшие по времени; среди нот аккорда — та, при выборе которой остальные ноты аккорда
	# ещё можно взять другими свободными клавишами (две ноты между клавишами с общей соседкой)
	var best := -1
	var near: Array = cands.filter(func(i): return absf(notes[i].t - ct) <= tmin + 0.02)
	near.sort_custom(func(a, b): return int(notes[a].ak == key) > int(notes[b].ak == key) or (int(notes[a].ak == key) == int(notes[b].ak == key) and notes[a].keys.size() < notes[b].keys.size()))
	if near.size() == 1:
		best = near[0]
	elif near.size() > 1:
		var chord: Array = []
		var t0: float = notes[near[0]].t
		for i in range(first, notes.size()):
			if notes[i].t > t0 + 0.03:
				break
			if notes[i].state == St.PENDING and notes[i].kind != Core.SLIDE and absf(notes[i].t - t0) < 0.03:
				chord.append(i)
		var free := {}
		for k in lanes:
			if held[k] == 0:
				free[k] = true
		for c in near:
			var rest: Array = chord.filter(func(i): return i != c)
			if _can_match(rest, free):
				best = c
				break
		if best < 0:
			best = near[0]
	if best >= 0:
		var bt: float = notes[best].t
		_hit(best, ct - bt)
		if exact:   # две ноты Pianista на одной клавише в один момент берутся одним нажатием
			for i in range(first, notes.size()):
				var q: Dictionary = notes[i]
				if q.t > bt + 0.012:
					break
				if i != best and q.state == St.PENDING and q.kind != Core.SLIDE and absf(q.t - bt) <= 0.012 and q.keys.size() == 1 and q.keys[0] == key:
					_hit(i, ct - q.t)
	else:
		_judge_time(ct)   # нажатие могло попасть в точку глиссандо

## Можно ли раздать нотам различные свободные клавиши (аккорды тут из 2–4 нот — перебор).
func _can_match(rest: Array, free: Dictionary) -> bool:
	if rest.is_empty():
		return true
	var n: Dictionary = notes[rest[0]]
	for k in n.keys:
		if free.has(k):
			free.erase(k)
			var ok := _can_match(rest.slice(1), free)
			free[k] = true
			if ok:
				return true
	return false

func release(key: int) -> void:
	if key >= 0 and key < lanes:
		held[key] = maxi(0, held[key] - 1)

func _lane_at(x: float) -> int:
	return clampi(int(x / (size.x / lanes)), 0, lanes - 1)

func get_local_from_screen(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p

func _input(e: InputEvent) -> void:
	if not running:
		return
	if e is InputEventKey and (e as InputEventKey).echo:
		return
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		for i in lanes:
			var a := InputConfig.action(lanes, i)
			if not InputMap.has_action(a):
				continue
			if e.is_action_pressed(a, false, true):
				press(i)
			elif e.is_action_released(a, true):
				release(i)
		return
	if e is InputEventScreenTouch:
		var pos: Vector2 = get_local_from_screen(e.position)
		if e.pressed:
			var l := _lane_at(pos.x)
			touch_lane[e.index] = l
			press(l)
		elif touch_lane.has(e.index):
			release(touch_lane[e.index])
			touch_lane.erase(e.index)
	elif e is InputEventScreenDrag and touch_lane.has(e.index):
		# палец переходит в соседнюю колонку — как в Pianista: глиссандо проводится движением
		var l := _lane_at(get_local_from_screen(e.position).x)
		if l != touch_lane[e.index]:
			release(touch_lane[e.index])
			touch_lane[e.index] = l
			press(l)

# ---------- отрисовка ----------
func _fade_a(dt: float) -> float:
	if fade == "off":
		return 1.0
	var f := dt / fall
	if fade == "mid":
		return clampf((0.72 - f) / 0.1, 0.0, 1.0) * clampf((f - 0.18) / 0.1, 0.0, 1.0)
	return clampf((f - 0.38) / 0.14, 0.0, 1.0)

func kw() -> float:
	return size.x / float(lanes)

## Центр позиции (в клавишах) по горизонтали без перспективы.
func x_of(pos: float) -> float:
	return (pos + 0.5) * kw()

## Перспектива: x = масштаб, y = экранная y. Для вида «Плоский» — без перспективы.
func _proj(dt: float, bar: float) -> Vector2:
	if view == "flat":
		return Vector2(1.0, bar - dt / fall * (bar - top_y))
	var hy := size.y * 0.025
	var z := dt / fall
	if z <= 0.0:
		return Vector2(1.0, bar - dt * (bar - hy) / fall)
	var s := maxf(0.0, 1.0 - z) / (1.0 + PA * z)
	return Vector2(s, hy + (bar - hy) * s)

func _sx(pos: float, s: float) -> float:
	var cx := size.x / 2.0
	return cx + (x_of(pos) - cx) * s

func _pill(xc: float, y: float, hw: float, hh: float, col: Color) -> void:
	var r := minf(hh, hw)
	var pts := PackedVector2Array()
	for k in 9:
		var a := PI / 2.0 + PI * k / 8.0
		pts.append(Vector2(xc - hw + r + cos(a) * r, y - sin(a) * r))
	for k in 9:
		var a := -PI / 2.0 + PI * k / 8.0
		pts.append(Vector2(xc + hw - r + cos(a) * r, y - sin(a) * r))
	draw_colored_polygon(pts, col)
	draw_line(Vector2(xc - hw + r, y - hh + 1.5), Vector2(xc + hw - r, y - hh + 1.5), Color(1, 1, 1, col.a * 0.7), 2.0)

func _draw() -> void:
	var W := size.x
	var H := size.y
	hs = clampf(H / 1000.0, 0.6, 1.0)
	top_y = 190.0 * hs
	var bar := H * 0.88
	var ct := clock - latency
	var w := kw()
	# подсветка подлёта: ближайшая нота каждой клавиши; ноты между клавишами подсвечивают обе
	var approach := PackedFloat32Array()
	approach.resize(lanes)
	var pair := PackedByteArray()
	pair.resize(lanes)
	for i in range(first, notes.size()):
		var n: Dictionary = notes[i]
		var d: float = n.t - ct
		if d > 0.65:
			break
		if n.state != St.PENDING:
			continue
		var a := clampf(1.0 - d / 0.65, 0.0, 1.0)
		for k in n.keys:
			approach[k] = maxf(approach[k], a)
			if n.between:
				pair[k] = 1
	# пол сцены
	var far := _proj(fall * 0.999, bar)
	var fy := maxf(far.y, top_y + 6.0)
	if view != "flat":
		var fs := (fy - H * 0.025) / (bar - H * 0.025)
		draw_polygon(PackedVector2Array([Vector2(W / 2.0 - W / 2.0 * fs, fy), Vector2(W / 2.0 + W / 2.0 * fs, fy), Vector2(W, bar), Vector2(0, bar)]),
			PackedColorArray([Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.13), Color(GOLD, 0.13)]))
	# дорожки: подсветка подлёта и нажатий; линии — в видах «Перспектива» и «Плоский»
	for k in lanes:
		var glow := maxf(approach[k] * 0.22, lane_flash[k] * 0.3) + (0.08 if held[k] > 0 else 0.0)
		if glow > 0.0:
			var c := BETWEEN if pair[k] else Color(1, 0.84, 0.5)
			# свет идёт вверх вдоль площадки: границы дорожки сходятся к точке схода
			var zs := [0.0, 0.16, 0.34, 0.55]
			var al := [1.0, 0.55, 0.2, 0.0]
			var prev_l := Vector2.ZERO
			var prev_r := Vector2.ZERO
			for q in zs.size():
				var Pq := _proj(zs[q] * fall, bar)
				var xl := _sx(float(k) - 0.5, Pq.x)
				var xr := _sx(float(k) + 0.5, Pq.x)
				var cur_l := Vector2(xl, Pq.y)
				var cur_r := Vector2(xr, Pq.y)
				if q > 0:
					draw_polygon(PackedVector2Array([prev_l, prev_r, cur_r, cur_l]),
						PackedColorArray([Color(c, glow * al[q - 1]), Color(c, glow * al[q - 1]), Color(c, glow * al[q]), Color(c, glow * al[q])]))
				prev_l = cur_l
				prev_r = cur_r
		if view != "stage" and k > 0:
			var top_s := far.x if view == "persp" else 1.0
			var xt := _sx(float(k) - 0.5, top_s)
			draw_line(Vector2(xt, fy), Vector2(k * w, bar), Color(GOLD, 0.22), 1.0)
	# связи: ленты удержаний, перемычки двойных, цепочки глиссандо
	var prev_slide := -1
	var back := maxi(0, first - 24)
	for i in range(back, notes.size()):
		var n: Dictionary = notes[i]
		var d: float = n.t - ct
		if d > fall:
			break
		var fa := 1.0 if n.state == St.HOLDING else _fade_a(d)
		if n.kind == Core.HOLD and n.end > n.t and (n.state != St.DONE):
			var P := _proj(maxf(d, 0.0) if n.state == St.HOLDING else d, bar)
			var T := _proj(minf(n.end - ct, fall * 0.999), bar)
			var w0 := w * 0.3 * P.x
			var w1 := w * 0.3 * T.x
			var x0 := _sx(n.pos, P.x)
			var x1 := _sx(n.pos, T.x)
			var ha := 0.55 if n.state == St.HOLDING else 0.3 * fa
			draw_polygon(PackedVector2Array([Vector2(x0 - w0, P.y), Vector2(x0 + w0, P.y), Vector2(x1 + w1, T.y), Vector2(x1 - w1, T.y)]),
				PackedColorArray([Color(1, 0.88, 0.6, ha), Color(1, 0.88, 0.6, ha), Color(1, 0.88, 0.6, ha * 0.2), Color(1, 0.88, 0.6, ha * 0.2)]))
		if n.state == St.DONE:
			if n.kind == Core.SLIDE:
				prev_slide = i
			continue
		if i + 1 < notes.size() and absf(notes[i + 1].t - n.t) < 0.02 and notes[i + 1].state == St.PENDING:
			var P2 := _proj(d, bar)
			draw_line(Vector2(_sx(n.pos, P2.x), P2.y), Vector2(_sx(notes[i + 1].pos, P2.x), P2.y), Color(GOLD, 0.55 * fa), maxf(2.0, 6.0 * P2.x))
		if n.kind == Core.SLIDE and i > 0:
			var pv: Dictionary = notes[i - 1]
			if n.t - pv.t < 0.3:
				# склеенная полоса: клавиши свайпа стоят вплотную; у трели полоса вертикальная — достаточно держать палец
				var A := _proj(maxf(pv.t - ct, 0.0), bar)
				var B := _proj(minf(d, fall * 0.999), bar)
				var ha := w * 0.5 * A.x
				var hb := w * 0.5 * B.x
				var xa := _sx(pv.pos, A.x)
				var xb := _sx(n.pos, B.x)
				draw_polygon(PackedVector2Array([Vector2(xa - ha, A.y), Vector2(xa + ha, A.y), Vector2(xb + hb, B.y), Vector2(xb - hb, B.y)]),
					PackedColorArray([Color(SLIDE_C, 0.9 * fa)]))
	# клавиши-ноты
	for i in range(back, notes.size()):
		var n: Dictionary = notes[i]
		var d: float = n.t - ct
		if d > fall:
			break
		if n.state == St.DONE:
			continue
		var fa := 1.0 if n.state == St.HOLDING else _fade_a(d)
		if fa <= 0.02:
			continue
		var P := Vector2(1.0, bar) if n.state == St.HOLDING else _proj(d, bar)
		if P.y < fy - 2.0:
			continue
		var xc := _sx(n.pos, P.x)
		var hw := w * (0.62 if n.between else 0.5) * P.x
		var hh := maxf(2.5, 9.0 * P.x)
		var col := BETWEEN if n.between else IVORY
		var chain_head: bool = n.kind != Core.SLIDE and i + 1 < notes.size() and notes[i + 1].kind == Core.SLIDE and notes[i + 1].t - n.t < 0.3
		if n.kind == Core.SLIDE or chain_head:
			col = SLIDE_C
		if n.kind != Core.SLIDE and not chain_head and (i + 1 < notes.size() and absf(notes[i + 1].t - n.t) < 0.02 or i > 0 and absf(notes[i - 1].t - n.t) < 0.02):
			col = Color(0.98, 0.84, 0.5) if not n.between else col
		_pill(xc, P.y, hw, hh, Color(col, fa))
		if n.between:
			draw_line(Vector2(xc, P.y - hh), Vector2(xc, P.y + hh), Color(0, 0, 0, 0.5 * fa), 2.0)
	# сцена под линией, клавиши и подписи
	draw_polygon(PackedVector2Array([Vector2(0, bar), Vector2(W, bar), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color(GOLD, 0.16), Color(GOLD, 0.16), Color(GOLD, 0.0), Color(GOLD, 0.0)]))
	for k in lanes:
		if lanes <= 6 and k < key_labels.size():
			draw_string(f_body, Vector2(k * w, H - 6), key_labels[k], HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(1, 1, 1, 0.3))
	draw_line(Vector2(0, bar), Vector2(W, bar), Color(GOLD, 0.25), 12.0)
	draw_line(Vector2(0, bar), Vector2(W, bar), Color(1.0, 0.89, 0.64, 0.95), 3.0)
	for f in fx:
		var u: float = f.t / 0.55
		var c := Vector2(x_of(f.x), bar)
		draw_arc(c, 14.0 + u * (95.0 if f.p else 70.0), 0, TAU, 40, Color(1.0, 0.89, 0.64, 1.0 - u), 4.0 * (1.0 - u) + 1.0)
		draw_arc(c, 6.0 + u * 45.0, 0, TAU, 28, Color(1, 1, 1, (1.0 - u) * 0.8), 2.0)
	for p in pop:
		var a: float = 1.0 - p.t / 0.6
		var col := Color(1, 0.89, 0.64, a) if p.p else Color(0.9, 0.85, 0.75, a)
		if p.get("miss", false):
			col = Color(0.75, 0.45, 0.4, a)
		draw_string(f_serif_i, Vector2(x_of(p.x) - 150.0, bar - 80 - p.t * 70.0), p.text, HORIZONTAL_ALIGNMENT_CENTER, 300, 38 if p.p else 30, col)
	if debug:
		_draw_debug(bar, ct)
	if lives >= 0:
		for hi in lives:
			draw_circle(Vector2(112.0 + hi * 30.0, 56.0), 10.0, Color(GOLD, 1.0) if hi < misses_left else Color(1, 1, 1, 0.18))
		draw_string(f_body, Vector2(98, 92), "ОШИБОК: %d" % lives, HORIZONTAL_ALIGNMENT_LEFT, 120, 12, Color(1, 1, 1, 0.4))
	# шапка
	draw_string(f_serif, Vector2(0, 78.0 * hs), _fmt(stats.score), HORIZONTAL_ALIGNMENT_CENTER, W, int(68 * hs), Color("fff2d0"))
	draw_string(f_body, Vector2(0, 108.0 * hs), "С Ч Ё Т", HORIZONTAL_ALIGNMENT_CENTER, W, maxi(11, int(14 * hs)), Color(0.7, 0.6, 0.39))
	if stats.combo > 1:
		var cs := int((44 + 5.0 * sin(combo_pulse)) * hs)
		draw_string(f_serif_i, Vector2(W - 190, 80.0 * hs), "×%d" % stats.combo, HORIZONTAL_ALIGNMENT_RIGHT, 170, cs, Color(1.0, 0.89, 0.64))
	draw_string(f_serif_i, Vector2(0, 148.0 * hs), title, HORIZONTAL_ALIGNMENT_CENTER, W, int(28 * hs), Color(0.91, 0.83, 0.63))
	draw_rect(Rect2(26, 168.0 * hs, W - 52, 3), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(26, 168.0 * hs, (W - 52) * clampf(clock / maxf(end_t, 1.0), 0.0, 1.0), 3), GOLD)

## Сетка отладки: 11 позиций исходной сетки и куда каждая попадает (клавиша или стык двух),
## окна оценки и счётчики нот между клавишами / глиссандо.
func _draw_debug(bar: float, ct: float) -> void:
	var W := size.x
	var y0 := bar - 46.0
	draw_rect(Rect2(0, y0 - 30, W, 58), Color(0, 0, 0, 0.55))
	for g in debug_map.size():
		var s: LaneLayout.Slot = debug_map[g]
		var x := W * (g + 0.5) / debug_map.size()
		var tx := x_of(s.pos)
		var c := BETWEEN if s.between else IVORY
		draw_line(Vector2(x, y0 - 12), Vector2(tx, bar), Color(c, 0.5), 1.5)
		draw_string(f_body, Vector2(x - 20, y0 - 12), str(g), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, c)
		var ks := PackedStringArray()
		for k in s.keys:
			ks.append(str(k + 1))
		draw_string(f_body, Vector2(x - 24, y0 + 8), "+".join(ks), HORIZONTAL_ALIGNMENT_CENTER, 48, 12, Color(c, 0.75))
	var info := "%s · %d клав. · окна ±%d/%d/%d мс · t=%.2f · между %d/%d · глисс %d/%d" % [
		LaneLayout.rule_name(layout.rule), lanes, int(PERFECT * 1000), int(GREAT * 1000), int(GOOD * 1000), ct,
		stats.between_hit, stats.between, stats.slide_hit, stats.slides]
	draw_string(f_body, Vector2(10, y0 - 36), info, HORIZONTAL_ALIGNMENT_LEFT, W - 20, 14, Color(1, 1, 1, 0.8))

func _fmt(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += " "
		out += s[i]
	return out
