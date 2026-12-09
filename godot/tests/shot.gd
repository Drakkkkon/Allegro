extends SceneTree
## Снимок игрового поля: godot --rendering-driver opengl3 --script res://tests/shot.gd -- <song> <mode> <keys> <t> <out.png> [view] [debug]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var song = JSON.parse_string(FileAccess.get_file_as_string("res://data/songs/%s.json" % a[0]))
	root.size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var g := GameView.new()
	g.position = Vector2(190, 0)
	g.size = Vector2(900, 720)
	root.add_child(g)
	var keys := int(a[2])
	g.setup(song, Core.chart(song, a[1], 2, keys), {"lanes": keys, "sampler": null, "title": str(song.get("title", "")),
		"view": a[5] if a.size() > 5 else "stage", "debug": a.size() > 6, "f_serif": ThemeDB.fallback_font, "f_serif_i": ThemeDB.fallback_font, "f_body": ThemeDB.fallback_font})
	g.clock = float(a[3])
	g.set_process(false)
	for i in 3:
		await process_frame
	g.queue_redraw()
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(a[4])
	quit()
