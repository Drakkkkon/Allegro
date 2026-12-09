extends SceneTree
## Автоигра: на каждой песне и в каждом режиме 4 / 6 / 11 клавиш жмёт клавиши ровно в момент нот
## (нота между клавишами — то левой, то правой соседкой; удержания держит; глиссандо проводит).
## Должно быть 0 промахов. Запуск: godot --headless --script res://tests/autoplay.gd

func _init() -> void:
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/songs/index.json"))
	var ids: Array = []
	for s in idx:
		ids.append(str(s.id))
	var bad := 0
	var total := 0
	var between := 0
	var slides := 0
	var holds := 0
	var step := maxi(1, ids.size() / 60)
	for si in range(0, ids.size(), step):
		var song = JSON.parse_string(FileAccess.get_file_as_string("res://data/songs/%s.json" % ids[si]))
		if not (song is Dictionary):
			continue
		for mode in Core.MODES:
			for keys in [4, 6, 11]:
				var ch := Core.chart(song, mode, 2, keys)
				for n in ch:
					if int(n[1]) < 0 or int(n[1]) > 10 or int(n[2]) > 2:
						print("BAD NOTE ", ids[si], " ", n)
						bad += 1
						break
				var g := GameView.new()
				g.setup(song, ch, {"lanes": keys, "sampler": null})
				var r := _autoplay(g)
				total += r.total
				between += r.between
				slides += r.slides
				holds += r.hold_ok
				if r.m > 0:
					bad += 1
					print("MISS %s %s %d: %d of %d" % [ids[si], mode, keys, r.m, r.total])
				g.free()
	print("songs %d, notes %d, between %d, slides %d, holds %d, failures %d" % [ids.size() / step, total, between, slides, holds, bad])
	quit(1 if bad else 0)

func _autoplay(g: GameView) -> Dictionary:
	var events: Array = []   # [t, kind 0 press / 1 release, key]
	for n in g.notes:
		var k: int = n.ak
		if n.kind == Core.SLIDE:
			events.append([n.t - 0.01, 0, k])
			events.append([n.t + 0.01, 1, k])
		else:
			events.append([n.t, 0, k])
			events.append([maxf(n.end, n.t) + 0.005, 1, k])
	events.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] > b[1]))
	g.held.fill(0)
	for e in events:
		g.clock = e[0]
		g._judge_time(e[0])
		if e[1] == 0:
			g.press(e[2])
		else:
			g.release(e[2])
	g.clock = g.end_t
	g._judge_time(g.end_t)
	if g.stats.m > 0 and OS.get_environment("AP_DEBUG") != "":
		for i in g.notes.size():
			var n: Dictionary = g.notes[i]
			if n.get("missed", false):
				for j in range(maxi(0, i - 4), mini(g.notes.size(), i + 4)):
					var q: Dictionary = g.notes[j]
					print("  %s %.3f end %.3f kind %d keys %s ak %d" % ["*" if j == i else " ", q.t, q.end, q.kind, q.keys, q.ak])
				print("  --")
	return g.stats
