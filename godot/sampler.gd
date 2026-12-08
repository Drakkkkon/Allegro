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
var voice := "grand"            # grand | organ | epiano | ...
var synth := {}                  # голос -> {stream, base, rel}

const SR := 22050
const BASEF := 262.5             # 22050/84: целое число отсчётов в периоде — петля без щелчка
# parts: [кратность, форма (0 sin,1 saw,2 square,3 tri), вес]; fm: [кратность, индекс]; a,d,s,r — огибающая; sus — звук держится петлёй
const SYN := {
	"organ": {"name": "Орган", "parts": [[0.5, 0, 0.8], [1, 0, 1.0], [1.5, 0, 0.45], [2, 0, 0.8], [4, 0, 0.35], [6, 0, 0.18]], "a": 0.012, "d": 0.05, "s": 0.92, "r": 0.07, "cut": 6000.0, "gain": 0.5, "sus": true, "vib": 5.8},
	"epiano": {"name": "Электропиано", "fm": [2.2, 1.4], "parts": [[1, 0, 1.0]], "a": 0.004, "d": 1.4, "s": 0.0, "r": 0.25, "cut": 7000.0, "gain": 0.8},
	"bell": {"name": "Колокольчик", "fm": [3.5, 2.0], "parts": [[1, 0, 1.0], [2.76, 0, 0.25]], "a": 0.002, "d": 2.2, "s": 0.0, "r": 0.5, "cut": 14000.0, "gain": 0.6},
	"saw": {"name": "Синт-пила", "parts": [[1, 1, 1.0], [2, 1, 0.3]], "a": 0.01, "d": 0.25, "s": 0.7, "r": 0.15, "cut": 3200.0, "gain": 0.3, "sus": true},
	"chip": {"name": "8-бит", "parts": [[1, 2, 1.0]], "a": 0.002, "d": 0.12, "s": 0.55, "r": 0.04, "cut": 9000.0, "gain": 0.3, "sus": true},
	"pad": {"name": "Пэд", "parts": [[1, 1, 0.6], [0.5, 3, 0.8], [2, 1, 0.2]], "a": 0.35, "d": 0.5, "s": 0.8, "r": 0.7, "cut": 1700.0, "gain": 0.4, "sus": true, "vib": 4.5},
	"strings": {"name": "Струнные", "parts": [[1, 1, 0.7], [2, 1, 0.15]], "a": 0.14, "d": 0.3, "s": 0.85, "r": 0.3, "cut": 3000.0, "gain": 0.35, "sus": true, "vib": 5.2},
	"brass": {"name": "Духовые", "parts": [[1, 1, 1.0], [2, 1, 0.5]], "a": 0.04, "d": 0.18, "s": 0.75, "r": 0.1, "cut": 1500.0, "gain": 0.35, "sus": true},
	"pluck": {"name": "Щипок", "parts": [[1, 1, 1.0], [2, 3, 0.4]], "a": 0.002, "d": 0.55, "s": 0.0, "r": 0.1, "cut": 1800.0, "gain": 0.55},
	"marimba": {"name": "Маримба", "fm": [4.0, 0.9], "parts": [[1, 0, 1.0], [4, 0, 0.08]], "a": 0.001, "d": 0.5, "s": 0.0, "r": 0.08, "cut": 9000.0, "gain": 0.8},
	"choir": {"name": "Хор", "parts": [[1, 1, 0.5], [1, 3, 0.8], [2, 0, 0.3]], "a": 0.2, "d": 0.4, "s": 0.85, "r": 0.4, "cut": 1400.0, "gain": 0.4, "sus": true, "vib": 5.0},
}

func _wave(kind: int, ph: float) -> float:
	var x := ph - floorf(ph)
	match kind:
		1: return 2.0 * x - 1.0
		2: return 1.0 if x < 0.5 else -1.0
		3: return 4.0 * absf(x - 0.5) - 1.0
	return sin(ph * TAU)

## Рендер одного голоса (до первой ноты нужен один раз): 16-бит моно, при sus — петля по периоду
func _render(id: String) -> void:
	var P: Dictionary = SYN[id]
	var sus: bool = P.get("sus", false)
	var secs: float = 1.1 if sus else minf(2.6, P.d * 2.2 + 0.1)
	var n := int(secs * SR)
	if sus:
		n = int(ceil(n / 84.0)) * 84     # ровное число периодов
	var loop_start := int(ceil(0.35 * SR / 84.0)) * 84
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var lp := 0.0
	var a_lp := clampf(TAU * P.cut / SR, 0.02, 1.0)
	var vib: float = P.get("vib", 0.0)
	var fm = P.get("fm", null)
	var norm := 0.0
	for pt in P.parts:
		norm += pt[2]
	for i in n:
		var t := float(i) / SR
		var env := 1.0
		if sus:
			var at: float = maxf(P.a, 0.001)
			env = minf(1.0, t / at) * (P.s + (1.0 - P.s) * exp(-maxf(0.0, t - at) / (P.d / 3.0)))
			if i >= loop_start:
				env = P.s   # плоский участок петли
			elif t > 0.3 and t < 0.35:
				pass
		else:
			env = minf(1.0, t / maxf(P.a, 0.001)) * exp(-maxf(0.0, t - P.a) / (P.d / 3.0))
		var v := 0.0
		var fm_term := 0.0
		if fm != null:
			fm_term = sin(t * BASEF * fm[0] * TAU) * fm[1] * exp(-t / (P.d / 4.0)) * 0.6
		for pt in P.parts:
			var ph: float = t * BASEF * pt[0]
			v += _wave(int(pt[1]), ph + fm_term) * pt[2]
		v /= maxf(norm, 0.001)
		lp += a_lp * (v - lp)
		var y := clampf(lp * env * P.gain, -1.0, 1.0)
		buf.encode_s16(i * 2, int(y * 32000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = SR
	st.stereo = false
	st.data = buf
	if sus:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = loop_start
		st.loop_end = n
	synth[id] = {"stream": st, "rel": float(P.r)}

func set_voice(id: String) -> void:
	voice = id
	if id != "grand" and SYN.has(id) and not synth.has(id):
		_render(id)

func _note_synth(midi: int, dur: float, vel: int) -> void:
	var sy: Dictionary = synth[voice]
	var pl: AudioStreamPlayer = null
	for p in players:
		if not p.playing:
			pl = p
			break
	if pl == null:
		pl = players[0]
	var v := pow(clampf(vel / 112.0, 0.12, 1.0), 0.8)
	var base_midi := 69.0 + 12.0 * log(BASEF / 440.0) / log(2.0)
	pl.stream = sy.stream
	pl.pitch_scale = pow(2.0, (midi - base_midi) / 12.0)
	pl.volume_db = volume_db + linear_to_db(0.45 + 0.8 * v) - 4.0
	pl.play()
	live.append({"p": pl, "stop_at": Time.get_ticks_msec() / 1000.0 + maxf(0.1, dur), "rel": maxf(0.05, sy.rel), "db": pl.volume_db})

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
	if voice != "grand" and synth.has(voice):
		_note_synth(midi, dur, vel)
		return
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
