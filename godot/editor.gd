class_name LevelEditor
extends VBoxContainer
## Редактор уровней (порт js/editor.js): сетка 7 дорожек, ноты и долгие ноты, прослушивание, сохранение в «Кастомные» с пометкой «ручной».
signal saved(item: Dictionary)
signal closed

const LEAD := 3.0
const LANES := 7
const ROWH := 64.0
const PAD := 14.0
const SCALES := {
	"major": ["До мажор", [60, 62, 64, 65, 67, 69, 71]],
	"minor": ["Ля минор", [57, 59, 60, 62, 64, 65, 67]],
	"penta": ["Пентатоника", [60, 62, 64, 67, 69, 72, 74]],
	"low": ["Низкий регистр", [48, 50, 52, 53, 55, 57, 59]],
}
const SNAPS := [1.0, 0.5, 0.25]

var sampler: Sampler
var bounds := {}
var notes: Array = []          # {b, l, len}
var bpm := 100
var bars := 16
var snap := 0.5
var tool := "tap"
var scale_key := "major"
var pend = null
var play_t0 := -1.0
var play_from := 0.0
var play_events: Array = []
var play_i := 0
var scroll: ScrollContainer
var grid: Control
var status: Label
var title_edit: LineEdit
var comp_edit: LineEdit
var btn_play: Button
var tool_btns := {}
var info: Label

func _beats() -> float:
	return bars * 4.0

func _sec(b: float) -> float:
	return b * 60.0 / bpm

func _tbtn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(TouchScroll.guard(cb))
	return b

func setup(s: Sampler, bnd: Dictionary) -> void:
	sampler = s
	bounds = bnd
	add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	var back := _tbtn("←", func(): _stop(); closed.emit())
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size = Vector2(80, 64)
	top.add_child(back)
	title_edit = LineEdit.new()
	title_edit.placeholder_text = "Название"
	title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_edit.add_theme_font_size_override("font_size", 24)
	top.add_child(title_edit)
	add_child(top)
	comp_edit = LineEdit.new()
	comp_edit.placeholder_text = "Автор (необязательно)"
	comp_edit.add_theme_font_size_override("font_size", 22)
	add_child(comp_edit)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 6)
	for t in [["tap", "Нота"], ["hold", "Долгая"], ["erase", "Стереть"]]:
		var b := _tbtn(t[1], func(): tool = t[0]; pend = null; _refresh())
		tool_btns[t[0]] = b
		r1.add_child(b)
	for sn in SNAPS:
		var b := _tbtn("1/%d" % int(4.0 / sn), func(): snap = sn; _refresh())
		tool_btns["s%s" % sn] = b
		r1.add_child(b)
	add_child(r1)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	r2.add_child(_tbtn("BPM −", func(): bpm = maxi(40, bpm - 5); _refresh()))
	r2.add_child(_tbtn("BPM +", func(): bpm = mini(240, bpm + 5); _refresh()))
	r2.add_child(_tbtn("Такты −", func(): bars = maxi(2, bars - 2); _trim(); _refresh()))
	r2.add_child(_tbtn("Такты +", func(): bars = mini(64, bars + 2); _refresh()))
	r2.add_child(_tbtn("Лад", func(): _next_scale()))
	add_child(r2)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 20)
	info.modulate = Color(1, 1, 1, 0.6)
	add_child(info)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	grid = Control.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.draw.connect(_draw_grid)
	grid.gui_input.connect(_grid_input)
	scroll.add_child(grid)
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 6)
	btn_play = _tbtn("▶ Слушать", _play)
	r3.add_child(btn_play)
	r3.add_child(_tbtn("Отмена", func(): if not notes.is_empty(): notes.pop_back(); pend = null; _refresh()))
	r3.add_child(_tbtn("Очистить", func(): notes.clear(); pend = null; _refresh()))
	r3.add_child(_tbtn("Сохранить", _save))
	add_child(r3)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 20)
	status.modulate = Color(1, 1, 1, 0.7)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(status)
	_refresh()

func _next_scale() -> void:
	var ks: Array = SCALES.keys()
	scale_key = ks[(ks.find(scale_key) + 1) % ks.size()]
	_refresh()

func _trim() -> void:
	notes = notes.filter(func(n): return n.b + n.len <= _beats())

func _refresh() -> void:
	for k in tool_btns:
		var b: Button = tool_btns[k]
		var on: bool = (k == tool) or (k.begins_with("s") and k != "tap" and k.trim_prefix("s") == "%s" % snap)
		b.modulate = Color(0.6, 1, 0.9) if on else Color.WHITE
	info.text = "%d BPM · %d тактов · %s · %d нот · %d с" % [bpm, bars, SCALES[scale_key][0], notes.size(), int(_sec(_beats()))]
	grid.custom_minimum_size = Vector2(0, _beats() * ROWH + PAD * 2)
	grid.queue_redraw()

func _col_w() -> float:
	return (grid.size.x - PAD * 2) / LANES

func _draw_grid() -> void:
	var w := grid.size.x
	var h := _beats() * ROWH + PAD * 2
	var cw := _col_w()
	var font := ThemeDB.fallback_font
	var i := 0
	while i <= int(_beats() / snap + 0.01):
		var b := i * snap
		var y := PAD + b * ROWH
		var bar := is_equal_approx(fmod(b, 4.0), 0.0)
		var beat := is_equal_approx(fmod(b, 1.0), 0.0)
		var a := 0.5 if bar else (0.2 if beat else 0.07)
		grid.draw_line(Vector2(PAD, y), Vector2(w - PAD, y), Color(1, 1, 1, a), 1.0)
		if bar and i < int(_beats() / snap):
			grid.draw_string(font, Vector2(2, y + 14), str(int(b / 4.0) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.45))
		i += 1
	for l in LANES + 1:
		grid.draw_line(Vector2(PAD + l * cw, PAD), Vector2(PAD + l * cw, h - PAD), Color(1, 1, 1, 0.18), 1.0)
	for n in notes:
		var x: float = PAD + n.l * cw + 4.0
		var y: float = PAD + n.b * ROWH
		if n.len > 0.0:
			grid.draw_rect(Rect2(x + 6, y, cw - 20, n.len * ROWH), Color(1, 1, 1, 0.45))
		grid.draw_rect(Rect2(x, y - 9, cw - 8, 18), Color.WHITE)
	if pend != null:
		grid.draw_rect(Rect2(PAD + pend.l * cw + 4, PAD + pend.b * ROWH - 9, cw - 8, 18), Color(0.5, 1, 0.9), false, 2.0)
	if play_t0 >= 0.0:
		var py := PAD + _play_beat() * ROWH
		grid.draw_line(Vector2(0, py), Vector2(w, py), Color(0.4, 0.8, 1), 2.0)

func _snap_b(y: float) -> float:
	var b := (y - PAD) / ROWH
	return clampf(roundf(b / snap) * snap, 0.0, _beats() - snap)

func _hit(b: float, l: int) -> int:
	for i in notes.size():
		var n = notes[i]
		if n.l == l and b >= n.b - 1e-6 and b <= n.b + n.len + 1e-6:
			return i
	return -1

var _grid_ms := 0

## Нота ставится при отпускании, если палец не тянул прокрутку (иначе листание сетки ставило бы ноты).
func _grid_input(e: InputEvent) -> void:
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch and not e.pressed:
		pos = e.position
	elif e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pos = e.position
	else:
		return
	if TouchScroll.dragged:
		return
	var now := Time.get_ticks_msec()
	if now - _grid_ms < 60:      # касание приходит и как касание, и как эмулированная мышь
		return
	_grid_ms = now
	var l := int(floorf((pos.x - PAD) / _col_w()))
	if l < 0 or l >= LANES:
		return
	var b := _snap_b(pos.y)
	var i := _hit(b, l)
	if tool == "erase":
		if i >= 0:
			notes.remove_at(i)
	elif tool == "tap":
		if i >= 0:
			notes.remove_at(i)
		else:
			notes.append({"b": b, "l": l, "len": 0.0})
			_pre(l)
	else:
		if pend != null and pend.l == l and b > pend.b:
			notes.append({"b": pend.b, "l": l, "len": b - pend.b})
			pend = null
			_pre(l)
		elif i >= 0:
			notes.remove_at(i)
			pend = null
		else:
			pend = {"b": b, "l": l}
			status.text = "Теперь нажмите ту же дорожку ниже — там долгая нота закончится."
	_refresh()

func _midis() -> Array:
	return SCALES[scale_key][1]

func _pre(l: int) -> void:
	sampler.note(_midis()[l], 0.5, 90)

func _play_beat() -> float:
	return play_from + (Time.get_ticks_msec() / 1000.0 - play_t0) * bpm / 60.0

func _stop() -> void:
	if play_t0 >= 0.0:
		play_t0 = -1.0
		sampler.stop_all()
	if btn_play:
		btn_play.text = "▶ Слушать"
	if grid:
		grid.queue_redraw()

func _play() -> void:
	if play_t0 >= 0.0:
		_stop()
		return
	play_from = maxf(0.0, (scroll.scroll_vertical - PAD) / ROWH)
	play_events = notes.filter(func(n): return n.b >= play_from - 1e-6)
	play_events.sort_custom(func(a, b): return a.b < b.b)
	play_i = 0
	play_t0 = Time.get_ticks_msec() / 1000.0 + 0.15
	btn_play.text = "■ Стоп"

func _process(_d: float) -> void:
	if play_t0 < 0.0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var m := _midis()
	while play_i < play_events.size() and play_t0 + _sec(play_events[play_i].b - play_from) <= now:
		var n = play_events[play_i]
		sampler.note(m[n.l], maxf(0.35, _sec(n.len)), 90)
		play_i += 1
	var b := _play_beat()
	if b >= _beats():
		_stop()
		return
	scroll.scroll_vertical = int(maxf(0.0, PAD + b * ROWH - scroll.size.y * 0.35))
	grid.queue_redraw()

func build_item() -> Dictionary:
	var item := {"id": "c_%x" % Time.get_unix_time_from_system(), "title": title_edit.text.strip_edges(), "composer": comp_edit.text.strip_edges(),
		"custom": true, "manual": true, "created": int(Time.get_unix_time_from_system() * 1000), "duration": snappedf(LEAD + _sec(_beats()) + 2.0, 0.1), "music": []}
	if item.title == "":
		item.title = "Мой уровень"
	if item.composer == "":
		item.composer = "Ручной уровень"
	var m := _midis()
	var sorted := notes.duplicate()
	sorted.sort_custom(func(a, b): return a.b < b.b or (a.b == b.b and a.l < b.l))
	var hard := []
	for n in sorted:
		var t := snappedf(LEAD + _sec(n.b), 0.001)
		var d := snappedf(_sec(n.len), 0.001)
		item.music.append([t, maxf(0.35, d), m[n.l], 90])
		hard.append([t, n.l, 1 if n.len > 0.0 else 0, d if n.len > 0.0 else 0.0])
	item["hard"] = hard
	item["virt"] = hard.duplicate(true)
	var last := -9.0
	var easy := []
	for n in hard:
		if n[0] - last < 0.45:
			continue
		last = n[0] + (n[3] if n[2] == 1 else 0.0)
		easy.append(n)
	item["easy"] = easy
	return item

func _save() -> void:
	if notes.is_empty():
		status.text = "Расставьте хотя бы несколько нот."
		return
	_stop()
	var item := build_item()
	Importer.finish_levels(item, bounds)
	saved.emit(item)
