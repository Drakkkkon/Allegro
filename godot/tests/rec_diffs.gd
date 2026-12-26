extends SceneTree
## Публичная сборка: три сложности «Pianista · записи» делаются из карты записи и проходятся без промахов.
func _init() -> void:
	var bad := 0
	for t in RecLib.tracks():
		var id := int(t.id)
		var counts := []
		for diff in RecLib.DIFFS:
			var ch := RecLib.load_chart(id, int(t.get("length_ms", 0)), diff)
			counts.append(ch.size())
			for keys in [4, 6, 11]:
				var g := GameView.new()
				g.setup({"music": []}, ch, {"lanes": keys, "sampler": null})
				var ev: Array = []
				for n in g.notes:
					if n.kind == Core.SLIDE:
						ev.append([n.t - 0.01, 0, n.ak]); ev.append([n.t + 0.01, 1, n.ak])
					else:
						ev.append([n.t, 0, n.ak]); ev.append([maxf(n.end, n.t) + 0.005, 1, n.ak])
				ev.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] > b[1]))
				for e in ev:
					g.clock = e[0]; g._judge_time(e[0])
					if e[1] == 0: g.press(e[2])
					else: g.release(e[2])
				g.clock = g.end_t; g._judge_time(g.end_t)
				if g.stats.m > 0:
					bad += 1; print("MISS ", id, diff, keys, g.stats.m)
				g.free()
		print(id, counts)
		if not (counts[0] <= counts[1] and counts[1] <= counts[2] + 1):
			print("  порядок сложностей нарушен")
	print("failures ", bad)
	quit(1 if bad else 0)
