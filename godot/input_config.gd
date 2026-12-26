class_name InputConfig
extends RefCounted
## Действия InputMap для дорожек: "k4_0".."k4_3", "k6_0".."k6_5", "k11_0".."k11_10".
## По умолчанию — клавиатура и геймпад; переназначения сохраняются в user://input_bindings.cfg.

const SAVE := "user://input_bindings.cfg"
const MODES := [4, 6, 11]

const DEFAULT_KEYS := {
	4: [KEY_D, KEY_F, KEY_J, KEY_K],
	6: [KEY_S, KEY_D, KEY_F, KEY_J, KEY_K, KEY_L],
	11: [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_SPACE, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON],
}
const ALT_KEYS := {
	4: [KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT],
	6: [KEY_Z, KEY_X, KEY_C, KEY_COMMA, KEY_PERIOD, KEY_SLASH],
	11: [],
}
## Геймпад (раскладка Xbox): левая рука — плечо/крестовина, правая — кнопки/плечо.
const DEFAULT_PAD := {
	4: [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_B],
	6: [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER],
	11: [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT,
		JOY_BUTTON_LEFT_STICK, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER],
}
## Курки как дополнительные кнопки крайних дорожек (ось > 0.5).
const TRIGGER_DEADZONE := 0.5

static func action(keys: int, i: int) -> String:
	return "k%d_%d" % [keys, i]

## Создаёт действия (если их нет) и применяет сохранённые привязки.
static func setup() -> void:
	for n in MODES:
		for i in n:
			var a := action(n, i)
			if not InputMap.has_action(a):
				InputMap.add_action(a, 0.2)
				_default(n, i)
	load_bindings()

static func _default(n: int, i: int) -> void:
	var a := action(n, i)
	InputMap.action_erase_events(a)
	if i < DEFAULT_KEYS[n].size():
		InputMap.action_add_event(a, _key(DEFAULT_KEYS[n][i]))
	if i < ALT_KEYS[n].size():
		InputMap.action_add_event(a, _key(ALT_KEYS[n][i]))
	if i < DEFAULT_PAD[n].size():
		var j := InputEventJoypadButton.new()
		j.button_index = DEFAULT_PAD[n][i]
		InputMap.action_add_event(a, j)
	if i == 0 or i == n - 1:
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_TRIGGER_LEFT if i == 0 else JOY_AXIS_TRIGGER_RIGHT
		m.axis_value = 1.0
		InputMap.action_add_event(a, m)

static func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

static func reset_defaults() -> void:
	for n in MODES:
		for i in n:
			_default(n, i)
	save_bindings()

## Заменяет привязку дорожки: событие того же типа (клавиатура / кнопка геймпада) заменяется новым.
static func rebind(keys: int, i: int, ev: InputEvent) -> void:
	var a := action(keys, i)
	for old in InputMap.action_get_events(a):
		if (old is InputEventKey and ev is InputEventKey) or (old is InputEventJoypadButton and ev is InputEventJoypadButton):
			InputMap.action_erase_event(a, old)
			break
	var e: InputEvent = ev.duplicate()
	if e is InputEventKey:
		var k := InputEventKey.new()
		k.physical_keycode = (e as InputEventKey).physical_keycode if (e as InputEventKey).physical_keycode != 0 else (e as InputEventKey).keycode
		e = k
	InputMap.action_add_event(a, e)
	save_bindings()

static func save_bindings() -> void:
	var cfg := ConfigFile.new()
	for n in MODES:
		for i in n:
			var a := action(n, i)
			var list := []
			for e in InputMap.action_get_events(a):
				if e is InputEventKey:
					list.append({"t": "key", "c": (e as InputEventKey).physical_keycode})
				elif e is InputEventJoypadButton:
					list.append({"t": "btn", "c": (e as InputEventJoypadButton).button_index})
				elif e is InputEventJoypadMotion:
					list.append({"t": "axis", "c": (e as InputEventJoypadMotion).axis, "v": (e as InputEventJoypadMotion).axis_value})
			cfg.set_value("bindings", a, list)
	cfg.save(SAVE)

static func load_bindings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	for a in cfg.get_section_keys("bindings"):
		if not InputMap.has_action(a):
			continue
		InputMap.action_erase_events(a)
		for d in cfg.get_value("bindings", a, []):
			match str(d.get("t", "")):
				"key":
					InputMap.action_add_event(a, _key(int(d.c)))
				"btn":
					var j := InputEventJoypadButton.new()
					j.button_index = int(d.c)
					InputMap.action_add_event(a, j)
				"axis":
					var m := InputEventJoypadMotion.new()
					m.axis = int(d.c)
					m.axis_value = float(d.get("v", 1.0))
					InputMap.action_add_event(a, m)

## Подпись привязок для экрана настроек.
static func label(keys: int, i: int) -> String:
	var parts := []
	for e in InputMap.action_get_events(action(keys, i)):
		if e is InputEventKey:
			parts.append(OS.get_keycode_string((e as InputEventKey).physical_keycode))
		elif e is InputEventJoypadButton:
			parts.append("Pad%d" % (e as InputEventJoypadButton).button_index)
		elif e is InputEventJoypadMotion:
			parts.append("LT" if (e as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_LEFT else "RT")
	return " / ".join(parts)
