extends SceneTree
var presses := 0
func _init() -> void:
	root.size = Vector2i(1280, 720)
	var sc := ScrollContainer.new()
	sc.size = Vector2(600, 600)
	sc.position = Vector2(100, 50)
	root.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(vb)
	for i in 60:
		var b := Button.new()
		b.text = "Кнопка %d" % i
		b.custom_minimum_size = Vector2(0, 80)
		b.pressed.connect(TouchScroll.guard(func(): presses += 1))
		vb.add_child(b)
	root.add_child(TouchScroll.new())
	for i in 4:
		await process_frame
	var y := 400.0
	_touch(true, Vector2(300, y))
	for i in 12:
		y -= 30.0
		await process_frame
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = Vector2(300, y)
		d.relative = Vector2(0, -30)
		Input.parse_input_event(d)
	await process_frame
	_touch(false, Vector2(300, y))
	for i in 6:
		await process_frame
	print("scroll=", sc.scroll_vertical, " presses=", presses)
	var ok1 := sc.scroll_vertical > 300 and presses == 0
	# обычный тап по кнопке всё ещё работает
	await create_timer(0.5).timeout
	_touch(true, Vector2(300, 100))
	await process_frame
	_touch(false, Vector2(300, 100))
	await process_frame
	print("tap presses=", presses)
	quit(0 if ok1 and presses == 1 else 1)
func _touch(down: bool, p: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = down
	t.position = p
	Input.parse_input_event(t)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = down
	m.position = p
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(m)
