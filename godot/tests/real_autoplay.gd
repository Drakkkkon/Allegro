extends SceneTree
## Автоигра по настоящим картам Pianista (личная сборка): три сложности × режимы 4 / 6 / 11 клавиш, 0 промахов.
func _init() -> void:
	var tr = JSON.parse_string(FileAccess.get_file_as_string("res://data/pianista/tracks.json"))
	var bad := 0
	var total := 0
	var runs := 0
	for ti in range(0, tr.size(), 3):
		var id := int(tr[ti].id)
		for diff in RecLib.DIFFS:
			var ch := RecLib.load_chart(id, 0, diff)
			if ch.is_empty() or not RecLib.has_real(id):
				print("NO REAL ", id, " ", diff)
				bad += 1
				continue
			for keys in [4, 6, 11]:
				var g := GameView.new()
				g.setup({"music": []}, ch, {"lanes": keys, "sampler": null, "exact": true})
				if g.notes.size() != ch.size():
					print("DROPPED ", id, " ", diff, " ", keys, ": ", ch.size() - g.notes.size())
					bad += 1
				var ev: Array = []
				for n in g.notes:
					if n.kind == Core.SLIDE:
						ev.append([n.t - 0.01, 0, n.ak])
						ev.append([n.t + 0.01, 1, n.ak])
					else:
						ev.append([n.t, 0, n.ak])
						ev.append([maxf(n.end, n.t) + 0.005, 1, n.ak])
				ev.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] > b[1]))
				for e in ev:
					g.clock = e[0]
					g._judge_time(e[0])
					if e[1] == 0:
						g.press(e[2])
					else:
						g.release(e[2])
				g.clock = g.end_t
				g._judge_time(g.end_t)
				total += g.stats.total
				runs += 1
				if g.stats.m > 0:
					bad += 1
					print("MISS %d %s %d: %d of %d" % [id, diff, keys, g.stats.m, g.stats.total])
				g.free()
	print("runs %d, notes %d, failures %d" % [runs, total, bad])
	quit(1 if bad else 0)
