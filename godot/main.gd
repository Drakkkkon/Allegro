extends Control
## Аллегро (Godot): меню, каталог с папками, выбор сложности, игра, итоги, настройки.

const SAVE := "user://allegro.json"
const SPEEDS := [1, 2, 3, 5]
const KEYSETS := {
	4: [KEY_D, KEY_F, KEY_J, KEY_K],
	6: [KEY_S, KEY_D, KEY_F, KEY_J, KEY_K, KEY_L],
	7: [KEY_S, KEY_D, KEY_F, KEY_SPACE, KEY_J, KEY_K, KEY_L],
}
const KEYNAMES := {4: ["D", "F", "J", "K"], 6: ["S", "D", "F", "J", "K", "L"], 7: ["S", "D", "F", "␣", "J", "K", "L"]}

var data := {"view": "flat", "fade": "off", "voice": "grand", "lanes": 7, "fingers": 2, "latency": 0, "speed": 2, "mode": "easy", "best": {}, "stars": {}}
var songs: Array = []
var sampler: Sampler
var root: Control
var stack: Array = []
var cur_song := {}
var vol_full := false
var open_groups := {}
var cur_comp := ""
var game: GameView
var preview := {"id": "", "notes": [], "i": 0, "t0": 0.0, "on": false}
var query := ""
var bounds := {}
var cloud: Cloud
var cloud_msg := ""
var customs: Array = []
var status_text := ""
const CUSTOM_DIR := "user://custom"

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	_load()
	var idx = JSON.parse_string(FileAccess.get_file_as_string(Cloud.data_path("songs/index.json")))
	songs = idx if idx is Array else []
	cloud = Cloud.new()
	add_child(cloud)
	sampler = Sampler.new()
	add_child(sampler)
	sampler.load_samples()
	var bd = JSON.parse_string(FileAccess.get_file_as_string(Cloud.data_path("songs/bounds.json")))
	bounds = bd if bd is Dictionary else {}
	sampler.set_voice(str(data.voice))
	DirAccess.make_dir_recursive_absolute(CUSTOM_DIR)
	get_window().files_dropped.connect(func(f: PackedStringArray): if f.size() > 0 and stack[-1] == "import": _import_path(f[0]))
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

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if game and game.running:
			game.pause(not game.paused)
		elif stack.size() > 1:
			_back()

func _load() -> void:
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			for k in d:
				data[k] = d[k]

func _save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

# ---------- общие элементы ----------
func _style(bg: Color, border: Color, r := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(r)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s

func _btn(text: String, cb: Callable, primary := false, selected := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 28)
	var white := primary or selected
	b.add_theme_stylebox_override("normal", _style(Color.WHITE if white else Color(0.06, 0.06, 0.06), Color(1, 1, 1, 0.25)))
	b.add_theme_stylebox_override("hover", _style(Color.WHITE if white else Color(0.14, 0.14, 0.14), Color(1, 1, 1, 0.5)))
	b.add_theme_stylebox_override("pressed", _style(Color(0.8, 0.8, 0.8), Color.WHITE))
	var fc := Color.BLACK if white else Color.WHITE
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc)
	b.add_theme_color_override("font_pressed_color", Color.BLACK)
	b.pressed.connect(cb)
	return b

func _label(text: String, size := 28, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _page(title: String, back := true) -> VBoxContainer:
	for c in root.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 28)
	root.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	if title != "":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		if back:
			h.add_child(_btn("‹", _back))
		var t := _label(title, 40)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		v.add_child(h)
	return v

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
	match name:
		"menu": _menu()
		"comps": _comps()
		"comp": _comp()
		"setup": _setup()
		"custom": _custom()
		"import": _import()
		"editor": _editor()
		"account": _account()
		"settings": _settings()
		"result": pass

func _menu() -> void:
	var v := _page("", false)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var t := _label("Аллегро", 84)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var tag := _label("классика в ритме", 28, Color(1, 1, 1, 0.5))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 60)
	v.add_child(sp2)
	v.add_child(_btn("Играть", func(): _go("comps"), true))
	v.add_child(_btn("Кастомные", func(): _go("custom")))
	var rowb := HBoxContainer.new()
	rowb.add_theme_constant_override("separation", 12)
	var bi := _btn("Импорт", func(): status_text = ""; _go("import"))
	var be := _btn("Редактор", func(): _go("editor"))
	bi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	be.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rowb.add_child(bi)
	rowb.add_child(be)
	v.add_child(rowb)
	v.add_child(_btn("Аккаунт" if cloud.uid == "" else "Аккаунт · " + cloud.email, func(): _go("account")))
	v.add_child(_btn("Настройки", func(): _go("settings")))
	var sp3 := Control.new()
	sp3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp3)
	var info := _label("Версия на Godot", 20, Color(1, 1, 1, 0.35))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)

func _surname(n: String) -> String:
	var p := n.split(" ")
	return p[p.size() - 1]

func _comps() -> void:
	var v := _page("Композиторы")
	var q := LineEdit.new()
	q.placeholder_text = "Произведение или композитор"
	q.text = query
	q.add_theme_font_size_override("font_size", 26)
	v.add_child(q)
	var list := _scroll(v)
	var fill := func():
		for c in list.get_children():
			c.queue_free()
		var needle := query.strip_edges().to_lower()
		if needle != "":
			for s in songs:
				if (s.title + " " + s.composer).to_lower().contains(needle):
					list.add_child(_song_btn(s, true))
			return
		var by := {}
		for s in songs:
			if not by.has(s.composer):
				by[s.composer] = []
			by[s.composer].append(s)
		var names: Array = by.keys()
		names.sort_custom(func(a, b): return by[a].size() > by[b].size() or (by[a].size() == by[b].size() and _surname(a) < _surname(b)))
		for n in names:
			var cb := _btn("%s · %d" % [n, by[n].size()], func(): cur_comp = n; _go("comp"))
			cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if Core.PORTRAIT.has(n):
				var tex = load("res://portraits/%s.png" % Core.PORTRAIT[n])
				if tex:
					cb.icon = tex
					cb.expand_icon = true
					cb.add_theme_constant_override("icon_max_width", 84)
					cb.custom_minimum_size.y = 100
			list.add_child(cb)
	q.text_changed.connect(func(t): query = t; fill.call())
	fill.call()

func _song_btn(s: Dictionary, with_comp := false) -> Button:
	var lv := Core.levels_of(s.get("level", {}))
	var txt: String = s.title
	if with_comp:
		txt += "\n" + s.composer
	var dur := int(s.duration) - 3
	txt += "\n%d:%02d · %s" % [dur / 60, dur % 60, " ".join(Core.MODES.map(func(m): return str(lv[m])))]
	var b := _btn(txt, func(): cur_song = s; vol_full = false; _go("setup"))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 24)
	return b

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
		list.add_child(_btn("%s %s · %d" % ["▾" if open else "▸", s.get("groupTitle", g), parts.size()], func(): open_groups[g] = not open; _render("comp"), false, open))
		if open:
			for p in parts:
				var b := _song_btn(p)
				var row := MarginContainer.new()
				row.add_theme_constant_override("margin_left", 36)
				row.add_child(b)
				list.add_child(row)

func _setup() -> void:
	var s := cur_song
	var v := _page("Произведение")
	var eff: Dictionary = s
	if vol_full and s.has("full"):
		eff = s.full
	v.add_child(_label(s.title if not (vol_full and s.has("full")) else s.full.title, 38))
	v.add_child(_label(("%s · %s · %s" % [s.composer, s.get("country", ""), s.get("years", "")]) if not s.get("custom", false) else s.composer + ("  · ручной" if s.get("manual", false) else "  · импорт"), 22, Color(1, 1, 1, 0.5)))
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
	v.add_child(_label("Сложность", 24, Color(1, 1, 1, 0.5)))
	var lv := Core.levels_of(eff.get("level", {}))
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	for m in Core.MODES:
		var key := "%s.%s" % [eff.id, m]
		var stars := int(data.stars.get(key, 0))
		var b := _btn("%s\n%d\n%s" % [Core.MODE_NAME[m], lv[m], "★".repeat(stars)], func(): data.mode = m; _save(); _render("setup"), false, data.mode == m)
		b.add_theme_font_size_override("font_size", 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h2.add_child(b)
	v.add_child(h2)
	v.add_child(_label("Скорость клавиш", 24, Color(1, 1, 1, 0.5)))
	var h3 := HBoxContainer.new()
	h3.add_theme_constant_override("separation", 8)
	for sp in SPEEDS:
		var b := _btn("×%d" % sp, func(): data.speed = sp; _save(); _render("setup"), false, data.speed == sp)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h3.add_child(b)
	v.add_child(h3)
	var best := int(data.best.get("%s.%s" % [eff.id, data.mode], 0))
	if best > 0:
		v.add_child(_label("Рекорд %d" % best, 26, Color(1, 1, 1, 0.7)))
	var sp4 := Control.new()
	sp4.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp4)
	v.add_child(_btn("■ Остановить" if preview.on else "▶ Прослушать отрывок", _toggle_preview))
	v.add_child(_btn("Начать", _start, true))

func _settings() -> void:
	var v := _page("Настройки")
	v = _scroll(v)
	v.add_child(_label("Звук", 24, Color(1, 1, 1, 0.5)))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	var vids := ["grand"] + Sampler.SYN.keys()
	for id in vids:
		var nm: String = "Рояль" if id == "grand" else Sampler.SYN[id].name
		fl.add_child(_btn(nm, func(): data.voice = id; _save(); sampler.set_voice(id); sampler.note(60, 0.6, 90); _render("settings"), false, data.voice == id))
	v.add_child(fl)
	v.add_child(_label("Число дорожек", 24, Color(1, 1, 1, 0.5)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for n in [4, 6, 7]:
		var b := _btn("%d" % n, func(): data.lanes = n; _save(); _render("settings"), false, data.lanes == n)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h)
	v.add_child(_label("Клавиши: " + " ".join(KEYNAMES[int(data.lanes)]), 22, Color(1, 1, 1, 0.5)))
	v.add_child(_label("Пальцы", 24, Color(1, 1, 1, 0.5)))
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	for n in [2, 3]:
		var b := _btn("%d" % n, func(): data.fingers = n; _save(); _render("settings"), false, data.fingers == n)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h2.add_child(b)
	v.add_child(h2)
	v.add_child(_label("Вид клавиш", 24, Color(1, 1, 1, 0.5)))
	var h4 := HBoxContainer.new()
	h4.add_theme_constant_override("separation", 8)
	for pair in [["flat", "Плоский"], ["persp", "Перспектива"]]:
		var b := _btn(pair[1], func(): data.view = pair[0]; _save(); _render("settings"), false, data.view == pair[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h4.add_child(b)
	v.add_child(h4)
	v.add_child(_label("Фейд клавиш", 24, Color(1, 1, 1, 0.5)))
	var h5 := HBoxContainer.new()
	h5.add_theme_constant_override("separation", 8)
	for pair in [["off", "Нет"], ["mid", "Только в середине"], ["start", "Только вначале"]]:
		var b := _btn(pair[1], func(): data.fade = pair[0]; _save(); _render("settings"), false, data.fade == pair[0])
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h5.add_child(b)
	v.add_child(h5)
	v.add_child(_btn("Обновить каталог песен", _update_catalog))
	v.add_child(_label(cloud_msg, 22, Color(0.6, 1, 0.8)))
	v.add_child(_label("Задержка звука: %d мс" % int(data.latency), 24, Color(1, 1, 1, 0.5)))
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
	v.add_child(_label("Общий аккаунт Drakkkkon: в облаке хранятся рекорды и звёзды. Свои уровни и настройки остаются на устройстве.", 22, Color(1, 1, 1, 0.6)))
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
	v.add_child(_label(cloud_msg, 24, Color(0.6, 1, 0.8)))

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
		list.add_child(_label("Пока пусто. Загрузите MIDI в «Импорт» или соберите уровень в «Редакторе».", 26, Color(1, 1, 1, 0.6)))
	for s in customs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var b := _song_btn(s, true)
		if s.manual:
			b.text += "  · ручной"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var x := _btn("✕", func(): DirAccess.remove_absolute("%s/%s.json" % [CUSTOM_DIR, s.id]); _render("custom"))
		row.add_child(x)
		list.add_child(row)

func _import() -> void:
	var v := _page("Импорт")
	v.add_child(_label("Загрузите ноты: MIDI, MusicXML (.xml, .musicxml, .mxl) или ABC — игра сама соберёт четыре уровня сложности.", 26, Color(1, 1, 1, 0.7)))
	v.add_child(_btn("Выбрать файл…", _pick_file, true))
	v.add_child(_label("На ПК файл можно перетащить в окно игры.", 22, Color(1, 1, 1, 0.45)))
	v.add_child(_label(status_text, 26, Color(0.6, 1, 0.8)))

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
	for c in root.get_children():
		c.queue_free()
	game = GameView.new()
	game.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(game)
	var n: int = int(data.lanes)
	game.setup(song, chart, {"lanes": n, "speed": data.speed, "latency": data.latency, "key_names": KEYNAMES[n],
		"keycodes": KEYSETS[n], "sampler": sampler, "title": eff.title, "view": data.view, "fade": data.fade})
	game.finished.connect(func(st): _result(eff, st))
	stack.append("game")
	var pb := _btn("II", func(): _pause_menu())
	pb.position = Vector2(20, 20)
	pb.add_theme_font_size_override("font_size", 22)
	game.add_child(pb)

func _pause_menu() -> void:
	game.pause(true)
	var m := ColorRect.new()
	m.color = Color(0, 0, 0, 0.85)
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.name = "PauseMenu"
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.custom_minimum_size = Vector2(420, 0)
	v.position = Vector2(150, 480)
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	v.add_child(_btn("Продолжить", func(): m.queue_free(); game.pause(false), true))
	v.add_child(_btn("Выйти", func(): m.queue_free(); _back()))
	game.add_child(m)

func _result(eff: Dictionary, st: Dictionary) -> void:
	if game:
		game.queue_free()
		game = null
	sampler.stop_all()
	var total: int = maxi(1, st.total)
	var acc: float = (st.p + st.g * 0.6) / total
	var stars := 5 if acc >= 0.95 else (4 if acc >= 0.85 else (3 if acc >= 0.7 else (2 if acc >= 0.5 else 1)))
	var key := "%s.%s" % [eff.id, data.mode]
	var is_new: bool = st.score > int(data.best.get(key, 0))
	if is_new:
		data.best[key] = st.score
	data.stars[key] = maxi(int(data.stars.get(key, 0)), stars)
	_save()
	stack.pop_back()
	var v := _page("Итоги", false)
	v.add_child(_label(eff.title, 32))
	v.add_child(_label("%d" % st.score + ("  · новый рекорд!" if is_new else ""), 64))
	v.add_child(_label("★".repeat(stars) + "☆".repeat(5 - stars), 56))
	v.add_child(_label("Идеально: %d\nХорошо: %d\nПромахов: %d\nМакс. серия: %d" % [st.p, st.g, st.m, st.max_combo], 30, Color(1, 1, 1, 0.8)))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	v.add_child(_btn("Ещё раз", _start, true))
	v.add_child(_btn("К произведению", func(): _render(stack[-1])))
