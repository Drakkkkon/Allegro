class_name Sampler
extends Node
## Рояль на записях Salamander Grand Piano (три силы удара). Пул из 40 проигрывателей, затухание после отпускания.

const NAMES := ["C", "Ds", "Fs", "A"]
const OFS := [0, 3, 6, 9]
const VOICES := 40

var layers := {1: [], 2: [], 3: []}   # слой -> [{midi, stream}]
var players: Array = []
var live: Array = []                   # {p, stop_at, rel}
var ready_ok := false
var volume_db := 0.0

func load_samples() -> void:
	for p in VOICES:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		players.append(pl)
	for m in range(21, 109, 3):
		var o := int(floor(m / 12.0)) - 1
		var k := OFS.find(m % 12)
		if k < 0:
			continue
		for l in range(1, 4):
			var path := "res://data/piano/%s%d_%d.ogg" % [NAMES[k], o, l]
			var st = load(path)
			if st:
				layers[l].append({"midi": m, "stream": st})
	ready_ok = layers[1].size() > 0

func note(midi: int, dur: float, vel: int = 80) -> void:
	if not ready_ok:
		return
	var layer := 1 if vel < 56 else (2 if vel < 92 else 3)
	var set: Array = layers[layer]
	var best = set[0]
	for s in set:
		if absi(s.midi - midi) < absi(best.midi - midi):
			best = s
	var pl: AudioStreamPlayer = null
	for p in players:
		if not p.playing:
			pl = p
			break
	if pl == null:
		pl = players[0]
	var v := pow(clampf(vel / 112.0, 0.12, 1.0), 0.85)
	pl.stream = best.stream
	pl.pitch_scale = pow(2.0, (midi - best.midi) / 12.0)
	pl.volume_db = volume_db + linear_to_db(0.5 + 0.7 * v) - 3.0
	pl.play()
	var rel := 2.2 if midi < 48 else (1.6 if midi < 60 else (1.1 if midi < 72 else (0.75 if midi < 84 else 0.45)))
	live.append({"p": pl, "stop_at": Time.get_ticks_msec() / 1000.0 + maxf(0.35, dur), "rel": rel, "db": pl.volume_db})

func stop_all() -> void:
	for p in players:
		p.stop()
	live.clear()

func _process(_d: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in range(live.size() - 1, -1, -1):
		var e = live[i]
		var p: AudioStreamPlayer = e.p
		if not p.playing:
			live.remove_at(i)
			continue
		var over: float = now - e.stop_at
		if over > 0.0:
			if over >= e.rel * 1.4:
				p.stop()
				live.remove_at(i)
			else:
				p.volume_db = e.db - 40.0 * (over / (e.rel * 1.4))
