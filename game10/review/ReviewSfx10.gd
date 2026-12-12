class_name ReviewSfx10 extends Node
## 지적 게임 효과음 — 파일 없이 그 자리에서 만든 짧은 소리(받을 것 없음).

const RATE := 22050
var bank := {}
var players: Array[AudioStreamPlayer] = []
var turn := 0


func _ready() -> void:
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -9.0
		add_child(p)
		players.append(p)
	# [주파수 Hz, 시작 초, 길이 초, 세기, 소음 섞기]
	bank["pin"] = _make([[190, 0.0, 0.09, 0.9, 0.25], [1500, 0.0, 0.025, 0.35, 0.6]])
	bank["save"] = _make([[660, 0.0, 0.11, 0.5, 0.0], [990, 0.08, 0.2, 0.5, 0.0]])
	bank["combo"] = _make([[784, 0.0, 0.08, 0.45, 0.0], [988, 0.06, 0.08, 0.45, 0.0], [1319, 0.12, 0.22, 0.5, 0.0]])
	bank["cancel"] = _make([[300, 0.0, 0.08, 0.4, 0.0], [210, 0.07, 0.12, 0.4, 0.0]])
	bank["stamp"] = _make([[95, 0.0, 0.16, 1.0, 0.35], [523, 0.1, 0.12, 0.35, 0.0], [784, 0.2, 0.3, 0.4, 0.0]])
	bank["rank"] = _make([[523, 0.0, 0.1, 0.45, 0.0], [659, 0.1, 0.1, 0.45, 0.0], [784, 0.2, 0.1, 0.45, 0.0], [1047, 0.3, 0.4, 0.5, 0.0]])
	bank["send"] = _make([[440, 0.0, 0.07, 0.4, 0.0], [554, 0.07, 0.07, 0.4, 0.0], [659, 0.14, 0.07, 0.4, 0.0], [880, 0.21, 0.25, 0.45, 0.0]])
	bank["err"] = _make([[150, 0.0, 0.22, 0.6, 0.3]])
	bank["warp"] = _make([[320, 0.0, 0.25, 0.3, 0.9], [640, 0.12, 0.2, 0.25, 0.0]])
	bank["tick"] = _make([[1200, 0.0, 0.02, 0.3, 0.3]])


func _make(notes: Array) -> AudioStreamWAV:
	var length := 0.0
	for n: Array in notes: length = maxf(length, float(n[1]) + float(n[2]))
	var cnt := int(length * RATE) + 1
	var buf := PackedFloat32Array()
	buf.resize(cnt)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n: Array in notes:
		var f := float(n[0]); var t0 := float(n[1]); var dur := float(n[2]); var amp := float(n[3]); var nz := float(n[4])
		var i0 := int(t0 * RATE)
		for i in int(dur * RATE):
			var t := float(i) / RATE
			var e := minf(1.0, t / 0.004) * exp(-4.5 * t / dur)
			var s := sin(TAU * f * t) * (1.0 - nz) + rng.randf_range(-1.0, 1.0) * nz
			if i0 + i < cnt: buf[i0 + i] += s * e * amp
	var data := PackedByteArray()
	data.resize(cnt * 2)
	for i in cnt:
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func play(key: String, pitch := 1.0) -> void:
	if not bank.has(key): return
	var p := players[turn % players.size()]
	turn += 1
	p.stream = bank[key]
	p.pitch_scale = pitch
	p.play()
