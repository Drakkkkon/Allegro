extends Control
## Аллегро (Godot): меню, каталог с папками, выбор сложности, игра, итоги, настройки.

const SAVE := "user://allegro.json"
## Скорость падения клавиш = время полёта от верха до линии (с). Фиксированная — одно значение для всех,
## регулируемая — уровни 1..10 (от 2.2 с до 0.44 с, что покрывает прежние ×1…×5).
const FIXED_FALL := 1.2
const FALL_SLOWEST := 2.2
const FALL_FASTEST := 0.44
const GAME_W_MAX := 900.0   # ширина игрового поля в горизонтали
const RULES := [["table", "Как в Pianista"], ["between", "Равномерно"], ["nearest", "Ближайшая"], ["direct", "Прямо"]]
const RULE_ID := {"table": LaneLayout.Rule.TABLE, "between": LaneLayout.Rule.BETWEEN, "nearest": LaneLayout.Rule.NEAREST, "direct": LaneLayout.Rule.DIRECT}

var data := {"view": "persp", "fade": "off", "voice": "grand", "lanes": 6, "rec_diff": "normal", "rule": "table", "tol": 0.2, "debug": false, "fingers": 2, "latency": 0, "speed": 2, "speed_mode": "fixed", "speed_level": 5, "mode": "normal", "best": {}, "stars": {}}
var songs: Array = []
var sampler: Sampler
var root: Control
var stack: Array = []
var cur_song := {}
var rec_msg := ""
var cur_rec := {}              # трек режима «Pianista · записи» (пусто — обычная игра)
var vol_full := false
var open_groups := {}
var cur_comp := ""
var game: GameView
var rebind := -1             # клавиша, ожидающая новую привязку (экран настроек)
var preview := {"id": "", "notes": [], "i": 0, "t0": 0.0, "on": false}
var query := ""
var bounds := {}
var cloud: Cloud
var cloud_msg := ""
var customs: Array = []
var status_text := ""
const CUSTOM_DIR := "user://custom"
# «Литография»: бумага, тёмно-зелёные чернила, бордовый акцент
const GOLD := Color("7a2e2a")      # акцент (бордо)
const IVORY := Color("2b3a2e")     # основной текст (зелёные чернила)
const DIM := Color("5f6b55")       # второстепенный текст
const INK := Color("f4eedb")       # текст на акценте
const PAPER := Color("e4dcc3")
const PAPER2 := Color("efe8d2")
const GREEN_B := Color("2b3a2e")
const FILL := Color(0.17, 0.23, 0.18, 0.06)
var f_body: Font
var f_serif: Font
var f_serif_i: Font
var f_serif_b: Font
var circle_mat: ShaderMaterial

func _fv(path: String, w: int) -> Font:
	var base := load(path)
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return v

func _init_ui() -> void:
	f_body = _fv("res://fonts/Manrope[wght].ttf", 600)
	f_serif = _fv("res://fonts/CormorantGaramond[wght].ttf", 600)
	f_serif_i = _fv("res://fonts/CormorantGaramond-Italic[wght].ttf", 600)
	f_serif_b = _fv("res://fonts/CormorantGaramond[wght].ttf", 700)
	var th := Theme.new()
	th.default_font = f_body
	theme = th
	circle_mat = ShaderMaterial.new()
	circle_mat.shader = load("res://circle.gdshader")

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	InputConfig.setup()
	_init_ui()
	_load()
	var idx = JSON.parse_string(FileAccess.get_file_as_string(Cloud.data_path("songs/index.json")))
	songs = idx if idx is Array else []
	cloud = Cloud.new()
	add_child(cloud)
	_auto_check.call_deferred()
	sampler = Sampler.new()
	add_child(sampler)
	sampler.load_samples()
	var bd = JSON.parse_string(FileAccess.get_file_as_string(Cloud.data_path("songs/bounds.json")))
	bounds = bd if bd is Dictionary else {}
	sampler.set_voice(str(data.voice))
	DirAccess.make_dir_recursive_absolute(CUSTOM_DIR)
	get_window().files_dropped.connect(func(f: PackedStringArray): if f.size() > 0 and stack[-1] == "import": _import_path(f[0]))
	add_child(TouchScroll.new())
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_go("menu")
	if str(data.get("acc_refresh", "")) != "":
		if await cloud.restore(str(data.get("acc_email", "")), str(data.acc_refresh)):
			_cloud_sync(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if stack.size() > 1:
			_back()
		else:
			get_tree().quit()

func _input(e: InputEvent) -> void:
	if rebind < 0:
		return
	var ok: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode != KEY_ESCAPE) \
		or (e is InputEventJoypadButton and e.pressed) \
		or (e is InputEventJoypadMotion and absf(e.axis_value) > InputConfig.TRIGGER_DEADZONE)
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		rebind = -1
		get_viewport().set_input_as_handled()
		_render("settings")
		return
	if ok:
		InputConfig.rebind(int(data.lanes), rebind, e)
		InputConfig.save_bindings()
		rebind = -1
		get_viewport().set_input_as_handled()
		_render("settings")

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if game and game.running:
			game.pause(not game.paused)
		elif stack.size() > 1:
			_back()

func _fall_time() -> float:
	if str(data.get("speed_mode", "fixed")) != "custom":
		return FIXED_FALL
	var t := (clampi(int(data.get("speed_level", 5)), 1, 10) - 1) / 9.0
	return lerpf(FALL_SLOWEST, FALL_FASTEST, t)

func _load() -> void:
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			for k in d:
				data[k] = d[k]
	# с 2.2.0: сложность и число дорожек как в Pianista
	data.mode = Core.MODE_OLD.get(str(data.mode), str(data.mode))
	if not Core.MODES.has(data.mode):
		data.mode = "normal"
	# с 2.3.0: сетка из 11 позиций, режимы 4 / 6 / 11 клавиш
	data.view = "persp"
	data.lanes = 11   # как в Pianista: всегда 11 клавиш
	data.fingers = 2
	if not RULE_ID.has(str(data.rule)) or not data.has("rule_v"):
		data.rule = "table"   # с 2.3.0 по умолчанию таблица Pianista
		data["rule_v"] = 1

func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

# ---------- общие элементы ----------
func _style(bg: Color, border: Color, r := 0, bw := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(r)
	sb.set_border_width_all(bw)
	sb.border_color = border
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb

func _btn(text: String, cb: Callable, primary := false, selected := false) -> Button:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 26)
	var gold := primary or selected
	var fillc := (GREEN_B if primary and not selected else GOLD)
	b.add_theme_stylebox_override("normal", _style(fillc if gold else Color(0, 0, 0, 0), GREEN_B if not selected else GOLD))
	b.add_theme_stylebox_override("hover", _style(fillc.lightened(0.12) if gold else Color(0.17, 0.23, 0.18, 0.1), GREEN_B))
	b.add_theme_stylebox_override("pressed", _style(fillc.darkened(0.2), GREEN_B))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var fc := INK if gold else IVORY
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc)
	b.add_theme_color_override("font_pressed_color", INK)
	b.button_down.connect(func(): _pop(b, 0.96))
	b.button_up.connect(func(): _pop(b, 1.0))
	b.pressed.connect(TouchScroll.guard(cb))
	return b

func _pop(c: Control, to: float) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(to, to), 0.08)

func _label(text: String, size := 28, col := IVORY, serif := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if serif:
		l.add_theme_font_override("font", f_serif_i)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _page(title: String, back := true) -> VBoxContainer:
	for c in root.get_children():
		c.queue_free()
	root.add_child(Backdrop.new())   # бумага
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.clip_contents = true
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 26)
	root.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(v)
	m.modulate.a = 0.0
	m.create_tween().tween_property(m, "modulate:a", 1.0, 0.28)
	if title != "":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		if back:
			var bb := _btn("‹", _back)
			bb.custom_minimum_size = Vector2(72, 72)
			h.add_child(bb)
		var t := _label(title, 52, IVORY, true)
		t.add_theme_font_override("font", f_serif_b)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(t)
		v.add_child(h)
	return v

## Плавное появление списка: каждая карточка выезжает с небольшой задержкой
func _stagger(box: Control, step := 0.045, max_n := 14) -> void:
	var i := 0
	for c in box.get_children():
		if i >= max_n:
			break
		c.modulate.a = 0.0
		var tw := c.create_tween()
		tw.tween_interval(i * step)
		tw.tween_property(c, "modulate:a", 1.0, 0.3)
		i += 1

func _mute(n: Node) -> void:
	for c in n.get_children():
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mute(c)

## Карточка-строка: содержимое + прозрачная кнопка поверх; золотая рамка при наведении
func _card(content: Control, cb: Callable, gold := false) -> PanelContainer:
	var p := PanelContainer.new()
	var normal := _style((PAPER2 if not gold else Color(GOLD, 0.12)), Color(GREEN_B, 0.55 if not gold else 1.0), 0, 1)
	var hover := _style(Color(0.17, 0.23, 0.18, 0.12), GOLD, 0, 2)
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	hover.content_margin_top = 10
	hover.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", normal)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(content)
	_mute(content)
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", hover))
	b.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", normal); _pop(p, 1.0))
	b.button_down.connect(func(): _pop(p, 0.97))
	b.button_up.connect(func(): _pop(p, 1.0))
	b.pressed.connect(TouchScroll.guard(cb))
	p.add_child(b)
	return p

func _portrait(name: String, sz := 72) -> Control:
	if Core.PORTRAIT.has(name):
		var tex = load("res://portraits/%s.png" % Core.PORTRAIT[name])
		if tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.custom_minimum_size = Vector2(sz, sz)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.material = circle_mat
			return tr
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(sz, sz)
	var sb := _style(Color(GOLD, 0.1), GOLD, sz / 2, 2)
	pc.add_theme_stylebox_override("panel", sb)
	var l := _label(_surname(name).substr(0, 1), int(sz * 0.5), GOLD, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc

func _scroll(v: VBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 12)
	sc.add_child(inner)
	return inner

# ---------- навигация ----------
func _go(name: String) -> void:
	_stop_preview()
	stack.append(name)
	_render(name)

func _back() -> void:
	_stop_preview()
	if game and game.running:
		game.running = false
		sampler.stop_all()
		game.queue_free()
		game = null
	if stack.size() > 1:
		stack.pop_back()
	_render(stack[-1])

func _render(name: String) -> void:
	if name != "player" and pl_node and pl_node.playing:
		pl_node.stop()
	match name:
		"menu": _menu()
		"comps": _program()
		"pianista": _pianista()
		"rec": _rec()
		"comp": _comp()
		"setup": _setup()
		"custom": _custom()
		"import": _import()
		"recdl": _recdl()
		"player": _player()
		"editor": _editor()
		"account": _account()
		"settings": _settings()
		"result": pass

func _menu() -> void:
	var land: bool = root.size.x > root.size.y
	var v := _page("", false)
	var t := _label("Аллегро", 96 if land else 120, IVORY, true)
	t.add_theme_font_override("font", f_serif_b)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tag := _label("ПРОГРАММА  ·  КЛАССИКА ДЛЯ ФОРТЕПИАНО", 22, DIM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var eq := EqBars.new()
	eq.custom_minimum_size = Vector2(0, 70)
	var info := _label("Версия " + Cloud.APP_VERSION, 20, Color(DIM, 0.7))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bx: Container
	if land:
		# горизонталь: слева заголовок, справа кнопки в две колонки
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 40)
		v.add_child(row)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.alignment = BoxContainer.ALIGNMENT_CENTER
		left.add_theme_constant_override("separation", 14)
		row.add_child(left)
		left.add_child(t)
		left.add_child(tag)
		left.add_child(eq)
		left.add_child(info)
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 12)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(g)
		bx = g
	else:
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(sp)
		v.add_child(t)
		v.add_child(tag)
		v.add_child(eq)
		var sp2 := Control.new()
		sp2.custom_minimum_size = Vector2(0, 30)
		v.add_child(sp2)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 14)
		v.add_child(vb)
		bx = vb
	var items: Array = [
		["Все произведения", func(): prog_sel = ""; _go("comps"), true],
		["Кастомные", func(): _go("custom"), false],
		["Редактор", func(): _go("editor"), false],
		["Плеер", func(): _go("player"), false],
		["Импорт и записи", func(): status_text = ""; _go("import"), false],
	]
	if app_upd.get("new", false):
		items.append(["Обновление %s — скачать" % app_upd.version, func(): OS.shell_open(app_upd.url), true])
	items.append(["Настройки", func(): _go("settings"), false])
	for it in items:
		var b := _btn(it[0], it[1], it[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bx.add_child(b)
	_stagger(bx, 0.07)
	if not land:
		var sp3 := Control.new()
		sp3.custom_minimum_size = Vector2(0, 40)
		v.add_child(sp3)
		v.add_child(info)
	# заголовок «выплывает»
	t.modulate.a = 0.0
	t.scale = Vector2(0.92, 0.92)
	t.pivot_offset = Vector2(340, 70)
	var tw := t.create_tween().set_parallel(true)
	tw.tween_property(t, "modulate:a", 1.0, 0.9)
	tw.tween_property(t, "scale", Vector2(1, 1), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _roman(n: int) -> String:
	var out := ""
	var vals := [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	for p in vals:
		while n >= int(p[0]):
			out += str(p[1])
			n -= int(p[0])
	return out + "."

func _surname(n: String) -> String:
	var p := n.split(" ")
	return p[p.size() - 1]

func _comps() -> void:
	var v := _page("Программа")
	var q := LineEdit.new()
	q.placeholder_text = "Произведение или композитор"
	q.text = query
	q.add_theme_font_size_override("font_size", 26)
	q.add_theme_color_override("font_placeholder_color", Color(DIM, 0.8))
	q.add_theme_color_override("font_color", IVORY)
	q.add_theme_stylebox_override("normal", _style(PAPER2, GREEN_B, 0))
	q.add_theme_stylebox_override("focus", _style(PAPER2, GOLD, 0))
	v.add_child(q)
	var list := _scroll(v)
	var fill := func():
		for c in list.get_children():
			c.queue_free()
		var needle := query.strip_edges().to_lower()
		if needle != "":
			var n := 0
			for s in songs:
				if (s.title + " " + s.composer).to_lower().contains(needle):
					list.add_child(_song_btn(s, true))
					n += 1
					if n >= 60:
						break
			_stagger(list)
			return
		var by := {}
		for s in songs:
			if not by.has(s.composer):
				by[s.composer] = []
			by[s.composer].append(s)
		var names: Array = by.keys()
		names.sort_custom(func(a, b): return by[a].size() > by[b].size() or (by[a].size() == by[b].size() and _surname(a) < _surname(b)))
		var ni := 0
		for n in names:
			ni += 1
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 16)
			var rn := _label(_roman(ni), 28, GOLD, true)
			rn.custom_minimum_size = Vector2(84, 0)
			rn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			h.add_child(rn)
			h.add_child(_portrait(n, 64))
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			var nl := _label(n, 30, IVORY, true)
			vb.add_child(nl)
			vb.add_child(_label("%d %s" % [by[n].size(), _pl(by[n].size())], 20, DIM))
			h.add_child(vb)
			var eq := Control.new()
			eq.set_script(preload("res://mini_eq.gd"))
			h.add_child(eq)
			list.add_child(_card(h, func(): cur_comp = n; _go("comp")))
		_stagger(list)
	q.text_changed.connect(func(t): query = t; fill.call())
	fill.call()
	var pills := HFlowContainer.new()
	pills.alignment = FlowContainer.ALIGNMENT_CENTER
	pills.add_theme_constant_override("h_separation", 10)
	pills.add_theme_constant_override("v_separation", 8)
	for pr in [["Кастомные", "custom"], ["Импорт", "import"], ["Редактор", "editor"], ["Настройки", "settings"]]:
		var pb := _btn(pr[0], func(): status_text = ""; _go(pr[1]), false)
		pb.add_theme_font_size_override("font_size", 18)
		pb.custom_minimum_size = Vector2(160, 54)
		pb.clip_text = false
		pills.add_child(pb)
	v.add_child(pills)

func _pl(n: int) -> String:
	var m10 := n % 10
	var m100 := n % 100
	if m10 == 1 and m100 != 11:
		return "произведение"
	if m10 >= 2 and m10 <= 4 and (m100 < 10 or m100 >= 20):
		return "произведения"
	return "произведений"

func _song_btn(s: Dictionary, with_comp := false) -> Control:
	var lv := Core.levels_of(s.get("level", {}))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.add_child(_label(s.title, 26, IVORY, true))
	if with_comp:
		vb.add_child(_label(s.composer, 19, DIM))
	var dur := int(s.duration) - 3
	vb.add_child(_label("%d:%02d  ·  %s" % [dur / 60, dur % 60, "  ".join(Core.MODES.map(func(m): return Core.level_text(lv[m])))], 19, Color(GOLD, 0.8)))
	return _card(vb, func(): cur_song = s; vol_full = false; _go("setup"))

## «Pianista · записи»: готовые записи с автокартами, сгруппированы по композиторам.
func _rec() -> void:
	var v := _page("Pianista · записи")
	var tr := RecLib.tracks()
	var have := 0
	for t in tr:
		if RecLib.has_audio(int(t.id)):
			have += 1
	var real_n := 0
	for t in tr:
		if RecLib.has_real(int(t.id)):
			real_n += 1
	var hint := "Записи, сложность как в Pianista. Доступно записей: %d из %d." % [have, tr.size()]
	if real_n > 0:
		hint += " Настоящие карты Pianista всех трёх сложностей: %d." % real_n
	v.add_child(_label(hint, 19, DIM))
	if have == 0:
		v.add_child(_label("Записей в этой сборке нет: соберите игру с PIANISTA_PACK=<папка import_pack> (см. README).", 19, GOLD))
	if rec_msg != "":
		v.add_child(_label(rec_msg, 20, GOLD))
		rec_msg = ""
	var list := _scroll(v)
	var by := {}
	for t in tr:
		if not by.has(t.composer):
			by[t.composer] = []
		by[t.composer].append(t)
	var names: Array = by.keys()
	names.sort_custom(func(a, b): return _surname(a) < _surname(b))
	for c in names:
		list.add_child(_label(c, 30, GOLD, true))
		for t in by[c]:
			var ok := RecLib.has_audio(int(t.id))
			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			row.modulate.a = 1.0 if ok else 0.4
			row.add_child(_label(str(t.title), 26, IVORY, true))
			var dr := HBoxContainer.new()
			dr.add_theme_constant_override("separation", 8)
			for d in RecLib.DIFFS:
				var best := int(data.best.get("rec_%d.rec.%s" % [int(t.id), d], 0))
				var txt: String = RecLib.DIFF_NAME[d] + ("\n%d" % best if best > 0 else "")
				var db := _btn(txt, func(): data.rec_diff = d; _save(); _start_rec(t))
				db.add_theme_font_size_override("font_size", 19)
				db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				dr.add_child(db)
			row.add_child(dr)
			list.add_child(row)
			if ok and str(t.get("credit", "")) != "":
				list.add_child(_label("Запись: " + str(t.credit), 16, DIM))
	_stagger(list, 0.015, 12)

func _pianista() -> void:
	var v := _page("Pianista")
	var more = JSON.parse_string(FileAccess.get_file_as_string("res://pianista_more.json"))
	if not (more is Dictionary):
		more = {}
	var by := {}
	for s in songs:
		if s.get("pianista", false):
			if not by.has(s.composer):
				by[s.composer] = []
			by[s.composer].append(s)
	var have := 0
	for c in by:
		have += by[c].size()
	var total := have
	for c in more:
		total += more[c].size()
	v.add_child(_label("Произведения из Pianista. Золотые есть в Аллегро (%d из %d), серые пока без свободных нот." % [have, total], 19, DIM))
	var list := _scroll(v)
	for c in more:
		if not by.has(c):
			by[c] = []
	var names: Array = by.keys()
	names.sort_custom(func(a, b): return _surname(a.split(" (")[0]) < _surname(b.split(" (")[0]))
	for c in names:
		list.add_child(_label(c, 30, GOLD, true))
		for s in by[c]:
			list.add_child(_song_btn(s))
		for t in more.get(c, []):
			var pn := PanelContainer.new()
			pn.add_theme_stylebox_override("panel", _style(Color(0.17, 0.23, 0.18, 0.03), Color(0.17, 0.23, 0.18, 0.08), 0))
			var vb := VBoxContainer.new()
			vb.add_child(_label(t, 24, Color(IVORY, 0.4), true))
			vb.add_child(_label("нет в игре", 17, Color(DIM, 0.5)))
			pn.add_child(vb)
			list.add_child(pn)
	_stagger(list, 0.015, 12)

func _comp() -> void:
	var v := _page(_surname(cur_comp))
	var list := _scroll(v)
	var items: Array = songs.filter(func(s): return s.composer == cur_comp)
	var groups := {}
	for s in items:
		if s.has("group"):
			if not groups.has(s.group):
				groups[s.group] = []
			groups[s.group].append(s)
	var seen := {}
	for s in items:
		var g = s.get("group", "")
		if g == "" or groups[g].size() < 2:
			list.add_child(_song_btn(s))
			continue
		if seen.has(g):
			continue
		seen[g] = true
		var parts: Array = groups[g].duplicate()
		parts.sort_custom(func(a, b): return int(a.get("part", 0)) < int(b.get("part", 0)))
		var open: bool = open_groups.get(g, false)
		var fh := HBoxContainer.new()
		fh.add_theme_constant_override("separation", 14)
		fh.add_child(_label("▾" if open else "▸", 28, GOLD))
		var fl := _label("%s" % s.get("groupTitle", g), 28, IVORY, true)
		fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fh.add_child(fl)
		fh.add_child(_label(str(parts.size()), 24, GOLD))
		list.add_child(_card(fh, func(): open_groups[g] = not open; _render("comp"), open))
		if open:
			var sub := VBoxContainer.new()
			sub.add_theme_constant_override("separation", 10)
			var mg := MarginContainer.new()
			mg.add_theme_constant_override("margin_left", 40)
			mg.add_child(sub)
			for p in parts:
				sub.add_child(_song_btn(p))
			list.add_child(mg)
			_stagger(sub, 0.08, 8)
	_stagger(list, 0.03, 12)

func _setup() -> void:
	var s := cur_song
	var v := _page("Произведение")
	var eff: Dictionary = s
	if vol_full and s.has("full"):
		eff = s.full
	var tl0 := _label(s.title if not (vol_full and s.has("full")) else s.full.title, 40, IVORY, true)
	tl0.add_theme_font_override("font", f_serif_b)
	v.add_child(tl0)
	v.add_child(_label(("%s · %s · %s" % [s.composer, s.get("country", ""), s.get("years", "")]) if not s.get("custom", false) else s.composer + ("  · ручной" if s.get("manual", false) else "  · импорт"), 22, Color(0.17, 0.23, 0.18, 0.5)))
	if s.has("full"):
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var b1 := _btn("Только эта часть", func(): vol_full = false; _render("setup"), false, not vol_full)
		var b2 := _btn("Всё произведение", func(): vol_full = true; _render("setup"), false, vol_full)
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b1)
		h.add_child(b2)
		v.add_child(h)
	v.add_child(_label("С Л О Ж Н О С Т Ь", 20, DIM))
	var lv := Core.levels_of(eff.get("level", {}))
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	var dyn := ["p", "mf", "f", "ff"]
	var di := 0
	for m in Core.MODES:
		var key := "%s.%s" % [eff.id, m]
		var stars := int(data.stars.get(key, 0))
		var sel: bool = data.mode == m
		var b := _btn("", func(): data.mode = m; _save(); _render("setup"), false, sel)
		b.custom_minimum_size = Vector2(0, 150)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner := VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fc := INK if sel else IVORY
		var g := _label(dyn[mini(di, dyn.size() - 1)], 44, fc, true)
		g.add_theme_font_override("font", f_serif_i)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var nm := _label(str(Core.MODE_NAME[m]).to_upper(), 17, fc)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var lvl := _label(("уровень " + str(Core.level_text(lv[m])) if str(Core.level_text(lv[m])) != "?" else "") + ("  " + "★".repeat(stars) if stars > 0 else ""), 15, fc)
		lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for l in [g, nm, lvl]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(l)
		b.add_child(inner)
		h2.add_child(b)
		di += 1
	v.add_child(h2)
	_speed_controls(v, "setup")
	var best := int(data.best.get("%s.%s" % [eff.id, data.mode], 0))
	if best > 0:
		v.add_child(_label("Рекорд %d" % best, 26, Color(0.17, 0.23, 0.18, 0.7)))
	var sp4 := Control.new()
	sp4.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp4)
	v.add_child(_btn("■ Остановить" if preview.on else "▶ Прослушать отрывок", _toggle_preview))
	var go := _btn("И Г Р А Т Ь", _start, true)
	go.add_theme_font_override("font", f_serif_b)
	go.add_theme_font_size_override("font_size", 34)
	v.add_child(go)

## Выбор скорости падения: фиксированная или регулируемая (уровни 1..10). Всё в одной строке, чтобы помещалось в горизонтали.
func _speed_controls(v: VBoxContainer, page: String) -> void:
	var custom: bool = str(data.get("speed_mode", "fixed")) == "custom"
	var lvl := clampi(int(data.get("speed_level", 5)), 1, 10)
	var tl := _label(_speed_text(custom, lvl), 24, Color(0.17, 0.23, 0.18, 0.5))
	v.add_child(tl)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for pair in [["fixed", "Фиксированная"], ["custom", "Регулируемая"]]:
		var b := _btn(pair[1], func(): data.speed_mode = pair[0]; _save(); _render(page), false, (pair[0] == "custom") == custom)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		h.add_child(b)
	if custom:
		var sl := HSlider.new()
		sl.min_value = 1
		sl.max_value = 10
		sl.step = 1
		sl.value = lvl
		sl.custom_minimum_size = Vector2(0, 50)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_stretch_ratio = 1.6
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.value_changed.connect(func(x):
			data.speed_level = int(x)
			_save()
			tl.text = _speed_text(true, int(x)))
		h.add_child(sl)
	v.add_child(h)

func _speed_text(custom: bool, lvl: int) -> String:
	if custom:
		return "Скорость падения · уровень %d из 10 (%.1f с до линии)" % [lvl, _fall_time()]
	return "Скорость падения · фиксированная (%.1f с до линии)" % FIXED_FALL

func _settings() -> void:
	var v := _page("Настройки")
	v = _scroll(v)
	v.add_child(_label("Звук", 24, Color(0.17, 0.23, 0.18, 0.5)))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	var vids := ["grand"] + Sampler.SYN.keys()
	for id in vids:
		var nm: String = "Рояль" if id == "grand" else Sampler.SYN[id].name
		fl.add_child(_btn(nm, func(): data.voice = id; _save(); sampler.set_voice(id); sampler.note(60, 0.6, 90); _render("settings"), false, data.voice == id))
	v.add_child(fl)
	v.add_child(_label("Привязки (клавиатура и геймпад) — нажмите, затем нужную кнопку", 20, Color(0.17, 0.23, 0.18, 0.45)))
	var kf := HFlowContainer.new()
	kf.add_theme_constant_override("h_separation", 6)
	kf.add_theme_constant_override("v_separation", 6)
	for i in int(data.lanes):
		var txt := "…" if rebind == i else InputConfig.label(int(data.lanes), i)
		var b := _btn("%d: %s" % [i + 1, txt], func(): rebind = i; _render("settings"), false, rebind == i)
		b.add_theme_font_size_override("font_size", 18)
		kf.add_child(b)
	v.add_child(kf)
	v.add_child(_btn("Сбросить привязки", func(): InputConfig.reset_defaults(); InputConfig.save_bindings(); rebind = -1; _render("settings")))
	v.add_child(_btn("Сетка отладки: " + ("вкл" if data.debug else "выкл"), func(): data.debug = not data.debug; _save(); _render("settings"), false, bool(data.debug)))
	_speed_controls(v, "settings")
	v.add_child(_label("Фейд клавиш", 24, Color(0.17, 0.23, 0.18, 0.5)))
	var h5 := HBoxContainer.new()
	h5.add_theme_constant_override("separation", 8)
	for pair in [["off", "Нет"], ["mid", "Только в середине"], ["start", "Только вначале"]]:
		var b := _btn(pair[1], func(): data.fade = pair[0]; _save(); _render("settings"), false, data.fade == pair[0])
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h5.add_child(b)
	v.add_child(h5)
	v.add_child(_btn("Проверить обновление приложения", _check_app))
	if app_upd.get("new", false):
		v.add_child(_btn("Скачать версию %s" % app_upd.version, func(): OS.shell_open(app_upd.url), true))
	v.add_child(_btn("Обновить каталог песен", _update_catalog))
	v.add_child(_label(cloud_msg, 22, Color("2f6b45")))
	v.add_child(_label("Задержка звука: %d мс" % int(data.latency), 24, Color(0.17, 0.23, 0.18, 0.5)))
	var sl := HSlider.new()
	sl.min_value = -200
	sl.max_value = 200
	sl.step = 5
	sl.value = data.latency
	sl.custom_minimum_size = Vector2(0, 50)
	sl.value_changed.connect(func(x): data.latency = int(x); _save())
	v.add_child(sl)

# ---------- аккаунт и обновления ----------
func _cloud_sync(show := true) -> void:
	var r: Dictionary = await cloud.sync(data.best, data.stars)
	if r.ok:
		data.best = r.best
		data.stars = r.stars
		data.acc_refresh = cloud.refresh
		_save()
	cloud_msg = r.msg
	if show and stack[-1] == "account":
		_render("account")

func _account() -> void:
	var v := _page("Аккаунт")
	v.add_child(_label("Общий аккаунт Drakkkkon: в облаке хранятся рекорды и звёзды. Свои уровни и настройки остаются на устройстве.", 22, Color(0.17, 0.23, 0.18, 0.6)))
	if cloud.uid != "":
		v.add_child(_label("Вы вошли: " + cloud.email, 28))
		v.add_child(_btn("Синхронизировать", func(): cloud_msg = "Синхронизация…"; _render("account"); _cloud_sync(), true))
		v.add_child(_btn("Выйти", func(): cloud.sign_out(); data.acc_refresh = ""; data.acc_email = ""; _save(); cloud_msg = ""; _render("account")))
	else:
		var em := LineEdit.new()
		em.placeholder_text = "Почта"
		em.text = str(data.get("acc_email", ""))
		em.add_theme_font_size_override("font_size", 26)
		v.add_child(em)
		var pw := LineEdit.new()
		pw.placeholder_text = "Пароль"
		pw.secret = true
		pw.add_theme_font_size_override("font_size", 26)
		v.add_child(pw)
		var go := func(reg: bool):
			cloud_msg = "Подождите…"
			var err: String = ""
			if reg:
				err = await cloud.sign_up(em.text.strip_edges(), pw.text)
			else:
				err = await cloud.sign_in(em.text.strip_edges(), pw.text)
			if err != "":
				cloud_msg = err
				_render("account")
				return
			data.acc_email = cloud.email
			data.acc_refresh = cloud.refresh
			_save()
			cloud_msg = "Вы вошли."
			await _cloud_sync(false)
			_render("account")
		v.add_child(_btn("Войти", func(): go.call(false), true))
		v.add_child(_btn("Создать аккаунт", func(): go.call(true)))
	v.add_child(_label(cloud_msg, 24, Color("2f6b45")))

var app_upd := {}

func _auto_check() -> void:
	if not data.get("rec_asked", false) and not _rec_missing().is_empty() and stack.size() > 0 and stack[-1] == "menu":
		data["rec_asked"] = true
		_save()
		_go("recdl")
	app_upd = await cloud.check_app()
	if app_upd.get("new", false) and stack.size() > 0 and stack[-1] == "menu":
		_render("menu")

func _check_app() -> void:
	cloud_msg = "Проверяю обновления…"
	_render("settings")
	app_upd = await cloud.check_app()
	cloud_msg = app_upd.msg
	if stack[-1] == "settings":
		_render("settings")

func _update_catalog() -> void:
	cloud_msg = "Проверяю обновления…"
	_render("settings")
	cloud_msg = await cloud.update_songs()
	var idx = JSON.parse_string(FileAccess.get_file_as_string(Cloud.data_path("songs/index.json")))
	songs = idx if idx is Array else songs
	if stack[-1] == "settings":
		_render("settings")

# ---------- свои уровни ----------
func _scan_customs() -> void:
	customs = []
	var d := DirAccess.open(CUSTOM_DIR)
	if d == null:
		return
	for f in d.get_files():
		if not f.ends_with(".json"):
			continue
		var j = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [CUSTOM_DIR, f]))
		if j is Dictionary and j.has("id"):
			customs.append({"id": j.id, "title": j.title, "composer": j.get("composer", "Свой уровень"), "level": j.get("level", {}), "duration": j.get("duration", 33), "custom": true, "manual": j.get("manual", false), "created": j.get("created", 0)})
	customs.sort_custom(func(a, b): return int(a.created) > int(b.created))

func _store_custom(item: Dictionary) -> void:
	var f := FileAccess.open("%s/%s.json" % [CUSTOM_DIR, item.id], FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(item))

func _custom() -> void:
	_scan_customs()
	var v := _page("Кастомные")
	var list := _scroll(v)
	if customs.is_empty():
		list.add_child(_label("Пока пусто. Загрузите MIDI в «Импорт» или соберите уровень в «Редакторе».", 26, Color(0.17, 0.23, 0.18, 0.6)))
	for s in customs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var b := _song_btn(s, true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var x := _btn("Удалить", func(): DirAccess.remove_absolute("%s/%s.json" % [CUSTOM_DIR, s.id]); _render("custom"))
		x.custom_minimum_size = Vector2(170, 0)
		row.add_child(x)
		list.add_child(row)

func _import() -> void:
	var v := _page("Импорт")
	v.add_child(_label("Загрузите ноты: MIDI, MusicXML (.xml, .musicxml, .mxl) или ABC — игра сама соберёт четыре уровня сложности.", 26, Color(0.17, 0.23, 0.18, 0.7)))
	v.add_child(_btn("Выбрать файл…", _pick_file, true))
	v.add_child(_label("На ПК файл можно перетащить в окно игры.", 22, Color(0.17, 0.23, 0.18, 0.45)))
	v.add_child(_label("Живые записи произведений: выберите файл пакета (.zip) один раз — записи сохранятся на устройстве.", 22, Color(0.17, 0.23, 0.18, 0.55)))
	v.add_child(_btn("Установить пакет записей…", _pick_pack))
	v.add_child(_label("Или скачайте записи из облака — игра загрузит недостающие сама.", 22, Color(0.17, 0.23, 0.18, 0.55)))
	v.add_child(_btn("Скачать записи из облака", func(): _go("recdl"), true))
	v.add_child(_label(status_text, 26, Color("2f6b45")))

# ---------- Плеер: слушать записи (ogg / mp3) ----------
const PLAYER_DIR := "user://player"
var pl_node: AudioStreamPlayer
var pl_id := ""
var pl_title := ""
var pl_btn: Button
var pl_seek: HSlider
var pl_time: Label
var pl_name: Label
var pl_drag := false

func _player_items() -> Array:
	var out: Array = []
	for sg in songs:
		if int(sg.get("live", 0)) == 1 and (FileAccess.file_exists("user://rec/%s.ogg" % sg.id) or ResourceLoader.exists("res://data/rec/%s.ogg" % sg.id)):
			out.append({"id": "r:" + str(sg.id), "title": str(sg.title), "sub": str(sg.composer)})
	var d := DirAccess.open(PLAYER_DIR)
	if d:
		for f in d.get_files():
			if f.get_extension().to_lower() in ["mp3", "ogg"]:
				out.append({"id": "f:" + f, "title": f.get_basename(), "sub": "Мои файлы"})
	return out

func _player_stream(id: String) -> AudioStream:
	if id.begins_with("r:"):
		return _rec_stream(id.substr(2))
	var p := "%s/%s" % [PLAYER_DIR, id.substr(2)]
	if p.get_extension().to_lower() == "mp3":
		var mp := AudioStreamMP3.new()
		mp.data = FileAccess.get_file_as_bytes(p)
		return mp
	return AudioStreamOggVorbis.load_from_file(p)

func _player() -> void:
	var v := _page("Плеер")
	if pl_node == null:
		pl_node = AudioStreamPlayer.new()
		add_child(pl_node)
		pl_node.finished.connect(func(): if pl_btn: pl_btn.text = "▶")
	v.add_child(_btn("Добавить mp3 / ogg…", _player_pick, true))
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _style(FILL, DIM, 0, 1))
	var bv := VBoxContainer.new()
	bar.add_child(bv)
	pl_name = _label(pl_title if pl_title != "" else "Выберите запись", 26, IVORY, true)
	pl_name.clip_text = true
	bv.add_child(pl_name)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pl_btn = _btn("⏸" if pl_node.playing else "▶", _player_toggle)
	pl_btn.custom_minimum_size = Vector2(90, 0)
	hb.add_child(pl_btn)
	pl_seek = HSlider.new()
	pl_seek.min_value = 0
	pl_seek.max_value = 1
	pl_seek.step = 0.001
	pl_seek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl_seek.custom_minimum_size = Vector2(0, 60)
	pl_seek.drag_started.connect(func(): pl_drag = true)
	pl_seek.drag_ended.connect(func(_c):
		pl_drag = false
		if pl_node.stream:
			pl_node.play(pl_seek.value * pl_node.stream.get_length()))
	hb.add_child(pl_seek)
	pl_time = _label("0:00", 22, DIM)
	hb.add_child(pl_time)
	bv.add_child(hb)
	v.add_child(bar)
	var list := _scroll(v)
	var items := _player_items()
	if items.is_empty():
		list.add_child(_label("Пока пусто. Скачайте записи в «Импорт и записи» или добавьте свои mp3 / ogg.", 24, DIM))
	for it in items:
		var b := _btn("%s  ·  %s" % [it.title, it.sub], func(): _player_play(it.id, it.title), false, it.id == pl_id)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		list.add_child(b)

func _player_play(id: String, title: String) -> void:
	var st := _player_stream(id)
	if st == null:
		pl_name.text = "Не удалось открыть"
		return
	pl_id = id
	pl_title = title
	pl_node.stream = st
	pl_node.play()
	pl_name.text = title
	pl_btn.text = "⏸"
	_render("player")

func _player_toggle() -> void:
	if pl_node.stream == null:
		return
	if pl_node.playing:
		pl_node.stream_paused = not pl_node.stream_paused
		pl_btn.text = "▶" if pl_node.stream_paused else "⏸"
	else:
		pl_node.play()
		pl_btn.text = "⏸"

func _player_tick() -> void:
	if stack[-1] != "player" or pl_node == null or pl_node.stream == null or not is_instance_valid(pl_seek):
		return
	var ln: float = pl_node.stream.get_length()
	var pos: float = pl_node.get_playback_position()
	if not pl_drag and ln > 0:
		pl_seek.set_value_no_signal(pos / ln)
	pl_time.text = "%d:%02d / %d:%02d" % [int(pos) / 60, int(pos) % 60, int(ln) / 60, int(ln) % 60]

func _player_pick() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.filters = PackedStringArray(["*.mp3,*.ogg;Аудио"])
	fd.files_selected.connect(func(ps):
		DirAccess.make_dir_recursive_absolute(PLAYER_DIR)
		for p in ps:
			var b := FileAccess.get_file_as_bytes(p)
			if b.is_empty():
				continue
			var f := FileAccess.open("%s/%s" % [PLAYER_DIR, p.get_file()], FileAccess.WRITE)
			if f:
				f.store_buffer(b)
		fd.queue_free()
		_render("player"))
	fd.canceled.connect(func(): fd.queue_free())
	add_child(fd)
	fd.popup_centered_ratio(0.9)

## Живая запись произведения: сначала user://rec (установленный пакет), затем внутри приложения.
func _rec_stream(id: String) -> AudioStream:
	var up := "user://rec/%s.ogg" % id
	if FileAccess.file_exists(up):
		return AudioStreamOggVorbis.load_from_file(up)
	var rp := "res://data/rec/%s.ogg" % id
	if ResourceLoader.exists(rp):
		return load(rp) as AudioStream
	return null

func _pick_pack() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.filters = PackedStringArray(["*.zip;Пакет записей"])
	fd.file_selected.connect(func(p): _install_pack(p); fd.queue_free())
	fd.canceled.connect(func(): fd.queue_free())
	add_child(fd)
	fd.popup_centered_ratio(0.9)

func _install_pack(path: String) -> void:
	var z := ZIPReader.new()
	if z.open(path) != OK:
		status_text = "Не удалось открыть пакет."
		_render("import")
		return
	DirAccess.make_dir_recursive_absolute("user://rec")
	var n := 0
	for f in z.get_files():
		if str(f).get_extension().to_lower() != "ogg":
			continue
		var fa := FileAccess.open("user://rec/" + str(f).get_file(), FileAccess.WRITE)
		if fa:
			fa.store_buffer(z.read_file(f))
			fa.close()
			n += 1
	z.close()
	status_text = "Установлено записей: %d." % n
	_render("import")

func _pick_file() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.use_native_dialog = true
	fd.filters = PackedStringArray(["*.mid,*.midi,*.kar,*.xml,*.musicxml,*.mxl,*.abc;Ноты"])
	fd.file_selected.connect(func(p): _import_path(p); fd.queue_free())
	fd.canceled.connect(func(): fd.queue_free())
	add_child(fd)
	fd.popup_centered_ratio(0.9)

func _import_path(path: String) -> void:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		status_text = "Не удалось прочитать файл."
		_render("import")
		return
	var parsed := Importer.parse_any(path, bytes)
	if parsed.has("error"):
		status_text = str(parsed.error)
		_render("import")
		return
	var base := path.get_file().get_basename().replace("_", " ")
	var item := Importer.build(parsed, {"id": "c_%x" % Time.get_ticks_usec(), "title": base}, bounds)
	if item.has("error"):
		status_text = str(item.error)
		_render("import")
		return
	_store_custom(item)
	status_text = "Готово: «%s» добавлен в «Кастомные»." % item.title
	_render("import")

func _editor() -> void:
	for c in root.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 20)
	root.add_child(m)
	var ed := LevelEditor.new()
	m.add_child(ed)
	ed.setup(sampler, bounds)
	ed.closed.connect(_back)
	ed.saved.connect(func(item):
		_store_custom(item)
		stack.pop_back()
		_go("custom"))

# ---------- прослушивание ----------
func _toggle_preview() -> void:
	if preview.on:
		_stop_preview()
	else:
		_start_preview()
	_render("setup")

func _stop_preview() -> void:
	preview.on = false
	if sampler:
		sampler.stop_all()

func _load_song(id: String) -> Dictionary:
	var path := Cloud.data_path("songs/%s.json" % id)
	if id.begins_with("c_"):
		path = "%s/%s.json" % [CUSTOM_DIR, id]
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

func _start_preview() -> void:
	var song := _load_song(cur_song.id)
	var m: Array = song.get("music", [])
	if m.is_empty():
		return
	var t0: float = m[0][0]
	var start := t0 if float(song.duration) - t0 < 45.0 else t0 + (float(song.duration) - t0) * 0.2
	preview.notes = m.filter(func(n): return n[0] >= start and n[0] <= start + 20.0)
	preview.i = 0
	preview.t0 = Time.get_ticks_msec() / 1000.0 - 0.0
	preview.start = start
	preview.on = true

func _process(_d: float) -> void:
	_player_tick()
	if preview.on:
		var el: float = Time.get_ticks_msec() / 1000.0 - preview.t0
		while preview.i < preview.notes.size() and preview.notes[preview.i][0] - preview.start <= el:
			var n = preview.notes[preview.i]
			sampler.note(int(n[2]), float(n[1]), int(n[3]))
			preview.i += 1
		if el > 20.5:
			_stop_preview()
			if stack[-1] == "setup":
				_render("setup")
			elif stack[-1] == "comps":
				_prog_detail()

# ---------- игра ----------
func _start() -> void:
	_stop_preview()
	var eff: Dictionary = cur_song
	if vol_full and cur_song.has("full"):
		eff = cur_song.full
	var song := _load_song(eff.id)
	if song.is_empty():
		return
	var chart := Core.chart(song, data.mode, int(data.fingers), int(data.lanes))
	cur_rec = {}
	# живая запись: ноты подогнаны под звук, синтезатор не играет
	var stream: AudioStream = null
	if song.has("track"):
		stream = _rec_stream(str(song.track))
		if stream == null:
			status_text = "Для «%s» нет записи. Скачайте записи: Меню → Импорт → «Скачать записи из облака» (или установите пакет)." % eff.title
			_render("import")
			return
		song = song.duplicate()
		song.music = []
	_launch(song, chart, eff.title, int(data.lanes), eff, stream)

## Общий запуск игрового поля. track — запись для режима Pianista (иначе ноты играет сэмплер).
func _launch(song: Dictionary, chart: Array, title: String, n: int, eff: Dictionary, track: AudioStream = null) -> void:
	for c in root.get_children():
		c.queue_free()
	var bd := Backdrop.new()
	bd.dark = true
	root.add_child(bd)
	game = GameView.new()
	game.set_anchors_preset(Control.PRESET_FULL_RECT)
	# игровое поле — на весь экран телефона (системные панели скрыты: immersive mode)
	game.offset_left = 0
	game.offset_right = 0
	game.clip_contents = true
	root.add_child(game)
	game.setup(song, chart, {"lanes": n, "fall": _fall_time(), "latency": data.latency,
		"rule": RULE_ID.get(str(data.rule), LaneLayout.Rule.TABLE), "tolerance": float(data.tol), "debug": bool(data.debug), "sampler": sampler, "title": title, "view": data.view, "fade": data.fade,
		"f_serif": f_serif, "f_serif_i": f_serif_i, "f_body": f_body, "track": track, "exact": bool(eff.get("exact", false)), "lives": 2 if (cur_rec.is_empty() and str(data.mode) == "master") else -1})
	game.failed.connect(_on_fail)
	game.finished.connect(func(st): _result(eff, st))
	stack.append("game")
	var pb := _btn("II", func(): _pause_menu())
	pb.position = Vector2(20, 22)
	pb.custom_minimum_size = Vector2(66, 66)
	pb.size = Vector2(66, 66)
	pb.add_theme_font_size_override("font_size", 24)
	game.add_child(pb)

## Режим «Pianista · записи»: запись + автокарта, сетка из 11 позиций, как в основной игре.
func _start_rec(t: Dictionary) -> void:
	_stop_preview()
	var id := int(t.id)
	var stream := RecLib.load_audio(id)
	if stream == null:
		rec_msg = "Нет записи для этого трека"
		_render("rec")
		return
	var diff := str(data.rec_diff)
	if not RecLib.DIFFS.has(diff):
		diff = "normal"
	var chart := RecLib.load_chart(id, int(t.get("length_ms", 0)), diff)
	cur_rec = t
	var title := "%s · %s" % [str(t.title), RecLib.DIFF_NAME[diff]]
	_launch({"music": []}, chart, title, int(data.lanes), {"id": "rec_%d" % id, "title": title, "diff": diff,
		"exact": RecLib.has_real(id)}, stream)

## «Мастер»: лимит ошибок исчерпан — песня начинается заново.
func _on_fail() -> void:
	if game:
		game.queue_free()
		game = null
	sampler.stop_all()
	if stack.size() > 0 and stack[-1] == "game":
		stack.pop_back()
	_retry()

func _retry() -> void:
	if cur_rec.is_empty():
		_start()
	else:
		_start_rec(cur_rec)

func _pause_menu() -> void:
	game.pause(true)
	var m := ColorRect.new()
	m.color = Color(0.03, 0.02, 0.01, 0.88)
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.name = "PauseMenu"
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(cc)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(460, 0)
	v.add_theme_constant_override("separation", 16)
	cc.add_child(v)
	var t := _label("Пауза", 64, IVORY, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(_btn("Продолжить", func(): m.queue_free(); game.pause(false), true))
	v.add_child(_btn("Выйти", func(): m.queue_free(); _back()))
	game.add_child(m)
	m.modulate.a = 0.0
	m.create_tween().tween_property(m, "modulate:a", 1.0, 0.2)

func _result(eff: Dictionary, st: Dictionary) -> void:
	if game:
		game.queue_free()
		game = null
	sampler.stop_all()
	var total: int = maxi(1, st.total)
	var acc: float = (st.p + st.gt * 0.8 + st.g * 0.6) / total
	var stars := 5 if acc >= 0.95 else (4 if acc >= 0.85 else (3 if acc >= 0.7 else (2 if acc >= 0.5 else 1)))
	var key := ("%s.%s" % [eff.id, data.mode]) if cur_rec.is_empty() else "%s.rec.%s" % [eff.id, eff.get("diff", "normal")]
	var is_new: bool = st.score > int(data.best.get(key, 0))
	if is_new:
		data.best[key] = st.score
	data.stars[key] = maxi(int(data.stars.get(key, 0)), stars)
	_save()
	stack.pop_back()
	var v := _page("Итоги", false)
	# горизонталь: слева заголовок, счёт и звёзды, справа детали и кнопки
	var land: bool = root.size.x > root.size.y
	var L: VBoxContainer = v
	var R: VBoxContainer = v
	if land:
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 40)
		v.add_child(row)
		L = VBoxContainer.new()
		L.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		L.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(L)
		R = VBoxContainer.new()
		R.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		R.alignment = BoxContainer.ALIGNMENT_CENTER
		R.add_theme_constant_override("separation", 14)
		row.add_child(R)
	var tl := _label(eff.title, 36, Color("e8d3a0"), true)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	L.add_child(tl)
	var sc := _label("0", 110, IVORY, true)
	sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	L.add_child(sc)
	var tw := create_tween()
	tw.tween_method(func(x: float): sc.text = _fmt_n(int(x)), 0.0, float(st.score), 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_new:
		var nr := _label("новый рекорд", 28, GOLD, true)
		nr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		L.add_child(nr)
	var sr := HBoxContainer.new()
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_theme_constant_override("separation", 14)
	L.add_child(sr)
	for i in 5:
		var s := _label("★" if i < stars else "☆", 80, GOLD if i < stars else Color(DIM, 0.6))
		s.pivot_offset = Vector2(34, 44)
		s.scale = Vector2.ZERO
		sr.add_child(s)
		var t2 := s.create_tween()
		t2.tween_interval(1.0 + i * 0.22)
		t2.tween_property(s, "scale", Vector2(1, 1), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var det := _label("Идеально: %d\nОтлично: %d\nХорошо: %d\nПромахов: %d\nМакс. серия: %d" % [st.p, st.gt, st.g, st.m, st.max_combo], 30, Color(IVORY, 0.85))
	det.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	R.add_child(det)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not land:
		v.add_child(sp)
	R.add_child(_btn("Ещё раз", _retry, true))
	R.add_child(_btn("К списку" if not cur_rec.is_empty() else "К произведению", func(): _render(stack[-1])))

func _fmt_n(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += " "
		out += s[i]
	return out


# ---------- Записи из облака (Google Диск, папка по ссылке) ----------
var rec_dl_busy := false
var rec_dl_text := ""

func _rec_manifest() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/rec_manifest.json"))
	return j.files if j is Dictionary and j.has("files") else {}

func _rec_missing() -> Array:
	var out := []
	var man := _rec_manifest()
	for name in man:
		if not FileAccess.file_exists("user://rec/" + str(name)):
			out.append(name)
	return out

func _recdl() -> void:
	var v := _page("Записи из облака")
	var man := _rec_manifest()
	var miss := _rec_missing()
	v.add_child(_label("Живые записи фортепиано хранятся в облаке, чтобы приложение весило меньше. Скачайте их один раз — они сохранятся на устройстве.", 26, Color(0.17, 0.23, 0.18, 0.7)))
	v.add_child(_label("Доступно: %d, уже на устройстве: %d, осталось скачать: %d." % [man.size(), man.size() - miss.size(), miss.size()], 26))
	if not rec_dl_busy and not miss.is_empty():
		v.add_child(_btn("Скачать недостающие", _rec_download, true))
	v.add_child(_label(rec_dl_text, 24, Color("2f6b45")))

func _rec_download() -> void:
	if rec_dl_busy:
		return
	rec_dl_busy = true
	DirAccess.make_dir_recursive_absolute("user://rec")
	var man := _rec_manifest()
	var miss := _rec_missing()
	var ok := 0
	var fail := 0
	for i in miss.size():
		var name := str(miss[i])
		rec_dl_text = "Скачиваю %d из %d: %s" % [i + 1, miss.size(), name]
		if stack[-1] == "recdl":
			_render("recdl")
		var tmp := "user://rec/" + name + ".part"
		var h := HTTPRequest.new()
		h.download_file = tmp
		h.timeout = 120
		add_child(h)
		var url := "https://drive.google.com/uc?export=download&id=" + str(man[name])
		var good := false
		if h.request(url) == OK:
			var res: Array = await h.request_completed
			if int(res[0]) == HTTPRequest.RESULT_SUCCESS and int(res[1]) == 200:
				var fa := FileAccess.open(tmp, FileAccess.READ)
				if fa and fa.get_length() > 1000 and fa.get_buffer(4).get_string_from_ascii() == "OggS":
					good = true
				if fa:
					fa.close()
		h.queue_free()
		if good:
			DirAccess.rename_absolute(tmp, "user://rec/" + name)
			ok += 1
		else:
			DirAccess.remove_absolute(tmp)
			fail += 1
	rec_dl_busy = false
	rec_dl_text = "Готово: скачано %d, не удалось %d." % [ok, fail] + (" Проверьте интернет и повторите." if fail > 0 else "")
	if stack[-1] == "recdl":
		_render("recdl")


# ---------- «Все произведения»: портреты композиторов, список слева, карточка справа (макет «Литография») ----------
var prog_rows := {}      # id -> {btn, n, c, t, tag}
var prog_detail: VBoxContainer
var prog_tab := "all"    # all | pianista
var prog_comp := ""      # фильтр по композитору (портрет)
var prog_sel := ""       # id выбранной строки
var prog_rec := {}       # выбранная запись Pianista (пусто — обычное произведение)
var prog_list: VBoxContainer
var prog_ports: HBoxContainer

func _prog_entries() -> Array:
	var all: Array = []
	if prog_tab == "all":
		for sg in songs + customs:
			all.append({"k": "s", "d": sg, "id": str(sg.id), "composer": str(sg.composer), "title": str(sg.title), "live": int(sg.get("live", 0)) == 1})
	for t in RecLib.tracks():
		all.append({"k": "r", "d": t, "id": "rec_%d" % int(t.id), "composer": str(t.composer), "title": str(t.title), "live": true})
	var cnt := {}
	for e in all:
		cnt[e.composer] = int(cnt.get(e.composer, 0)) + 1
	var names: Array = cnt.keys()
	names.sort_custom(func(a, b): return cnt[a] > cnt[b] or (cnt[a] == cnt[b] and _surname(a) < _surname(b)))
	var rank := {}
	for i in names.size():
		rank[names[i]] = i
	var idx := {}
	for i in all.size():
		idx[all[i].id] = i
	all.sort_custom(func(a, b): return rank[a.composer] < rank[b.composer] or (rank[a.composer] == rank[b.composer] and idx[a.id] < idx[b.id]))
	return all

func _program() -> void:
	_scan_customs()
	prog_rows = {}
	var land: bool = root.size.x > root.size.y
	for c in root.get_children():
		c.queue_free()
	root.add_child(Backdrop.new())
	var split: BoxContainer = HBoxContainer.new() if land else VBoxContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.clip_contents = true
	split.add_theme_constant_override("separation", 0)
	root.add_child(split)
	var left := MarginContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.15
	for k in ["left", "right", "top", "bottom"]:
		left.add_theme_constant_override("margin_" + k, 20)
	split.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	# шапка: назад, заголовок, вкладки
	var hd := HBoxContainer.new()
	hd.add_theme_constant_override("separation", 12)
	var bb := _btn("‹", _back)
	bb.custom_minimum_size = Vector2(64, 56)
	bb.clip_text = false
	bb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(bb)
	var tt := _label("Произведения", 34, IVORY, true)
	tt.add_theme_font_override("font", f_serif_b)
	tt.autowrap_mode = TextServer.AUTOWRAP_OFF
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hd.add_child(tt)
	for tb in [["Все", "all"], ["Pianista", "pianista"]]:
		var b := _btn(tb[0], func(): prog_tab = tb[1]; prog_comp = ""; prog_sel = ""; prog_rec = {}; _render("comps"), false, prog_tab == tb[1])
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(130 if tb[1] == "pianista" else 84, 52)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.clip_text = false
		hd.add_child(b)
	lv.add_child(hd)
	# портреты композиторов
	var ps := ScrollContainer.new()
	ps.custom_minimum_size = Vector2(0, 96)
	ps.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(ps)
	prog_ports = HBoxContainer.new()
	prog_ports.add_theme_constant_override("separation", 12)
	ps.add_child(prog_ports)
	var q := LineEdit.new()
	q.placeholder_text = "Произведение или композитор"
	q.text = query
	q.add_theme_font_size_override("font_size", 20)
	q.add_theme_color_override("font_placeholder_color", Color(DIM, 0.8))
	q.add_theme_color_override("font_color", IVORY)
	q.add_theme_stylebox_override("normal", _style(PAPER2, GREEN_B, 0))
	q.add_theme_stylebox_override("focus", _style(PAPER2, GOLD, 0))
	lv.add_child(q)
	prog_list = _scroll(lv)
	prog_list.add_theme_constant_override("separation", 0)
	# правая карточка
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rsb := _style(PAPER2, GREEN_B, 0, 0)
	rsb.border_width_left = 2 if land else 0
	rsb.border_width_top = 0 if land else 2
	rsb.content_margin_left = 30
	rsb.content_margin_right = 30
	rsb.content_margin_top = 20
	rsb.content_margin_bottom = 20
	right.add_theme_stylebox_override("panel", rsb)
	split.add_child(right)
	prog_detail = VBoxContainer.new()
	prog_detail.add_theme_constant_override("separation", 10)
	right.add_child(prog_detail)
	var all := _prog_entries()
	# портреты: «Все» и композиторы текущей вкладки
	var seen := {}
	var all_chip := _prog_chip(null, "Все", "")
	prog_ports.add_child(all_chip)
	for e in all:
		if seen.has(e.composer):
			continue
		seen[e.composer] = true
		prog_ports.add_child(_prog_chip(e.composer, _surname(e.composer), e.composer))
	if prog_sel == "" and not all.is_empty():
		_prog_pick(all[0], false)
	elif prog_sel != "":
		for e in all:
			if e.id == prog_sel:
				_prog_pick(e, false)
	q.text_changed.connect(func(t): query = t; _prog_fill(all))
	_prog_fill(all)
	_prog_detail()

func _prog_chip(comp, label: String, key: String) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(76, 90)
	var sel: bool = prog_comp == key
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.16) if sel else Color(0, 0, 0, 0)
		sb.border_width_bottom = 3 if sel else 0
		sb.border_color = GOLD
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pc: Control
	if comp == null:
		var l := _label("Все", 22, IVORY, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(56, 56)
		pc = l
	else:
		pc = _portrait(str(comp), 56)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mute(pc)
	v.add_child(pc)
	if comp != null:
		var nl := _label(label, 12, IVORY if sel else DIM)
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		nl.clip_text = true
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nl)
	b.add_child(v)
	b.pressed.connect(TouchScroll.guard(func():
		prog_comp = key
		_render("comps")))
	return b

func _prog_fill(all: Array) -> void:
	for c in prog_list.get_children():
		c.queue_free()
	prog_rows = {}
	var needle := query.strip_edges().to_lower()
	var idx := 0
	for e in all:
		if prog_comp != "" and e.composer != prog_comp:
			continue
		if needle != "" and not (e.title + " " + e.composer).to_lower().contains(needle):
			continue
		idx += 1
		prog_list.add_child(_prog_row(e, idx))
		if idx >= 400:
			break
	_prog_mark()

func _prog_pick(e: Dictionary, redraw := true) -> void:
	prog_sel = e.id
	_stop_preview()
	if e.k == "s":
		cur_song = e.d
		vol_full = false
		prog_rec = {}
	else:
		prog_rec = e.d
	if redraw:
		_prog_mark()
		_prog_detail()

func _prog_row(e: Dictionary, idx: int) -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 46)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -8
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := _label(_roman(idx), 20, GOLD, true)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.custom_minimum_size = Vector2(78, 0)
	var c := _label(_surname(e.composer).to_upper(), 13, DIM)
	c.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.custom_minimum_size = Vector2(96, 0)
	c.clip_text = true
	var t := _label(str(e.title), 20, IVORY, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag := _label("ЖИВАЯ ИГРА" if e.live else "MIDI", 11, Color("2f6b45") if e.live else DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.custom_minimum_size = Vector2(84, 0)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l in [n, c, t, tag]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
	b.add_child(h)
	b.pressed.connect(TouchScroll.guard(func(): _prog_pick(e)))
	prog_rows[e.id] = {"btn": b, "n": n, "c": c, "t": t, "tag": tag, "live": e.live}
	return b

func _prog_mark() -> void:
	for id in prog_rows:
		var r: Dictionary = prog_rows[id]
		var sel: bool = id == prog_sel
		var sb := StyleBoxFlat.new()
		sb.bg_color = GOLD if sel else Color(0, 0, 0, 0)
		for st in ["normal", "hover", "pressed"]:
			r.btn.add_theme_stylebox_override(st, sb)
		r.n.add_theme_color_override("font_color", INK if sel else GOLD)
		r.c.add_theme_color_override("font_color", INK if sel else DIM)
		r.t.add_theme_color_override("font_color", INK if sel else IVORY)
		r.tag.add_theme_color_override("font_color", INK if sel else (Color("2f6b45") if r.live else DIM))

func _prog_detail() -> void:
	for c in prog_detail.get_children():
		c.queue_free()
	var is_rec := not prog_rec.is_empty()
	var comp: String = str(prog_rec.composer) if is_rec else str(cur_song.get("composer", ""))
	if comp == "":
		return
	var v := prog_detail
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.add_child(_portrait(comp, 60))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var yrs: String = str(cur_song.get("years", "")) if not is_rec else ""
	info.add_child(_label(comp + ((" · " + yrs) if yrs != "" else ""), 17, DIM, true))
	var live: bool = is_rec or int(cur_song.get("live", 0)) == 1
	var tg := _label("ЖИВАЯ ИГРА · запись" if live else "MIDI · ноты", 13, Color("2f6b45") if live else DIM)
	info.add_child(tg)
	top.add_child(info)
	v.add_child(top)
	var ttl := _label(str(prog_rec.title) if is_rec else str(cur_song.title), 32, IVORY, true)
	ttl.add_theme_font_override("font", f_serif_b)
	v.add_child(ttl)
	var secs := int(prog_rec.get("length_ms", 0)) / 1000 if is_rec else int(cur_song.duration) - 3
	var modes: Array = RecLib.DIFFS if is_rec else Core.MODES
	var cur_mode: String = str(data.rec_diff) if is_rec else str(data.mode)
	var key0 := "rec_%d.rec.%s" % [int(prog_rec.get("id", 0)), cur_mode] if is_rec else "%s.%s" % [cur_song.get("id", ""), cur_mode]
	var best := int(data.best.get(key0, 0))
	var meta := "%d мин %02d с" % [secs / 60, secs % 60]
	if best > 0:
		meta += "  ·  рекорд %d" % best
	v.add_child(_label(meta, 16, DIM))
	v.add_child(_label("С Л О Ж Н О С Т Ь", 14, DIM))
	var lvs := Core.levels_of(cur_song.get("level", {})) if not is_rec else {}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var dyn := ["p", "mf", "f", "ff"]
	var di := 0
	for m in modes:
		var sel: bool = cur_mode == m
		var b := _btn("", func():
			if is_rec:
				data.rec_diff = m
			else:
				data.mode = m
			_save()
			_prog_detail(), false, sel)
		b.custom_minimum_size = Vector2(0, 88)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner := VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fc := INK if sel else IVORY
		var g := _label(dyn[mini(di, 3)], 28, fc, true)
		g.add_theme_font_override("font", f_serif_i)
		var nm := _label((str(RecLib.DIFF_NAME[m]) if is_rec else str(Core.MODE_NAME[m])).to_upper(), 12, fc)
		var ls := "" if is_rec else str(Core.level_text(lvs[m]))
		var lvl := _label("уровень " + ls if ls != "" and ls != "?" else " ", 12, fc)
		for l in [g, nm, lvl]:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(l)
		b.add_child(inner)
		row.add_child(b)
		di += 1
	v.add_child(row)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	if not is_rec:
		var pv := _btn("■ Остановить" if preview.on else "▶ Прослушать отрывок", func(): _toggle_preview_prog())
		pv.add_theme_font_size_override("font_size", 19)
		v.add_child(pv)
	var go := _btn("И Г Р А Т Ь", func(): _prog_play(), true)
	go.add_theme_font_override("font", f_serif_b)
	go.add_theme_font_size_override("font_size", 30)
	v.add_child(go)

func _prog_play() -> void:
	if not prog_rec.is_empty():
		_start_rec(prog_rec)
	else:
		_start()

func _toggle_preview_prog() -> void:
	if preview.on:
		_stop_preview()
	else:
		_start_preview()
	_prog_detail()
