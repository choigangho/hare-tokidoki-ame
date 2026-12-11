class_name SoundSteps10 extends SoundPart10
## 발소리: Pace10.step 신호를 받아 바닥 재질별 소리를 3D 로. 값은 표 steps 구역.

var steps := {}               # 바닥 → Array[AudioStream]
var last_step := -1
var cfg := {}


func setup() -> void:
	cfg = SoundTable10.sec("steps")
	var n := 0
	for s: String in cfg.get("surfaces", []):
		var a: Array[AudioStream] = []
		for i in 30:
			var p := Sound10.AUDIO + "steps/%s_%d.ogg" % [s, i]
			if not ResourceLoader.exists(p):
				break
			a.append(load(p))
		steps[s] = a
		n += a.size()
	snd.count_steps = n
	if Pace10.shared:
		Pace10.shared.step.connect(_on_step)


func _on_step(who: Node3D, pos: Vector3, surface: String, speed: float) -> void:
	var d := Director10.shared
	var is_player := who == Player10.shared
	var is_shiori := who is Figure10 and (who as Figure10).id == "shiori"
	if not is_player and not is_shiori:
		return
	if is_shiori and d and d.cur_era >= int(cfg.get("shiori_silent_from_era", 2030)):
		return                    # 2036: 그녀 발소리 없음(연출 D3)
	var s := Sound10.surface_of(surface)
	var wet := d.rain if d else 0.0
	if wet > SoundTable10.f(cfg, "puddle_rain_min") and s == "concrete" and randf() < SoundTable10.f(cfg, "puddle_chance"):
		s = "water"               # 비 오면 가끔 물 밟는 소리
	var a: Array = steps.get(s, [])
	var ov: Dictionary = cfg.get("room_override", {})
	if is_player and ov.has(snd.room_cur):
		var bk := SoundLib10.waves(String(ov[snd.room_cur]))
		if not bk.is_empty():
			a = bk
	if a.is_empty():
		a = steps.get("concrete", [])
	if a.is_empty():
		return
	var i := randi() % a.size()
	if a.size() > 1 and i == last_step:
		i = (i + 1) % a.size()
	last_step = i
	var sp := clampf(speed / SoundTable10.f(cfg, "speed_div", 3.0), SoundTable10.f(cfg, "speed_min"), SoundTable10.f(cfg, "speed_max"))
	var db := SoundTable10.f(cfg, "player_db" if is_player else "shiori_db") + linear_to_db(sp)
	var jit := SoundTable10.f(cfg, "pitch_jitter")
	var pitch := (SoundTable10.f(cfg, "shiori_pitch", 1.0) if is_shiori else 1.0) * randf_range(1.0 - jit, 1.0 + jit)
	snd.play_3d(a[i], pos, db, pitch, SoundTable10.f(cfg, "max_distance", 30.0))
