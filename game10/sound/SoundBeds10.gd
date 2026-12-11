class_name SoundBeds10 extends SoundPart10
## 바탕 고리(assets/audio/beds/<이름>.ogg). 방 종류 → 저절로 트는 바탕은 표 beds.room_bed({"방종류":["이름", 볼륨]}). set_bed 로 덮어씀.

var beds := {}                # 이름 → {player, vol(지금), to(목표), spd}
var bed_forced := {}          # 이름 → 목표 볼륨(set_bed 로 정한 것, 없으면 저절로)
var cfg := {}


func setup() -> void:
	cfg = SoundTable10.sec("beds")


func _bed_player(n: String) -> Dictionary:
	if beds.has(n):
		return beds[n]
	var st: AudioStream = null
	for p: String in ["res://assets/audio/beds/%s.ogg" % n, Sound10.AUDIO + "beds/%s.ogg" % n]:
		if ResourceLoader.exists(p):
			st = load(p)
			break
	if st == null:
		beds[n] = {}
		return beds[n]
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	var pl := AudioStreamPlayer.new()
	pl.stream = st
	pl.bus = SoundTable10.bus("ambient")
	pl.volume_db = -80.0
	add_child(pl)
	beds[n] = {"player": pl, "vol": 0.0, "to": 0.0, "spd": 0.5}
	return beds[n]


## 바탕 하나를 vol(0~1)로 sec 초에 걸쳐. vol < 0 이면 다시 저절로(방 따라).
func set_bed(n: String, vol: float, sec := 2.0) -> void:
	var b := _bed_player(n)
	if b.is_empty():
		return
	if vol < 0.0:
		bed_forced.erase(n)
	else:
		bed_forced[n] = vol
	b["spd"] = 1.0 / maxf(0.05, sec)


func tick(dt: float) -> void:
	var auto := {}
	var rb: Dictionary = cfg.get("room_bed", {})
	if rb.has(snd.room_cur):
		var e: Array = rb[snd.room_cur]
		auto[String(e[0])] = float(e[1])
		_bed_player(String(e[0]))
	var follow := SoundTable10.f(cfg, "follow_auto", 0.6)
	var lo := SoundTable10.f(cfg, "min_audible", 0.001)
	for n: String in beds:
		var b: Dictionary = beds[n]
		if b.is_empty():
			continue
		var to := float(bed_forced.get(n, auto.get(n, 0.0)))
		b["vol"] = U.approach(float(b["vol"]), to, dt, float(b["spd"]) if bed_forced.has(n) else follow)
		var pl := b["player"] as AudioStreamPlayer
		pl.volume_db = linear_to_db(maxf(0.0001, float(b["vol"])))
		if float(b["vol"]) > lo and not pl.playing:
			pl.play()
		elif float(b["vol"]) <= lo and pl.playing:
			pl.stop()
