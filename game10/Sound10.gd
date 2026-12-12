class_name Sound10 extends Node3D
## 발소리·빗소리 — 언리얼 UAsaSound 옮김.
## 소리 파일: game10/data/audio/steps/<바닥>_<n>.ogg, fx/<이름>.wav (tools/godot10/sync.py 가 make_audio.py 로 만듦)

static var shared: Sound10

const SURFS := ["concrete", "wood", "gravel", "grass", "metal", "water", "tile"]
const AUDIO := U.DATA + "audio/"

var steps := {}               # 바닥 → Array[AudioStream]
var last_step := -1
var loops := {}               # 이름 → AudioStreamPlayer
var cover := 0.0
var cover_s := 0.0
var cover_t := 0.0
var umb_a := 0.0
var pool: Array[AudioStreamPlayer3D] = []
var pool_i := 0


func _init() -> void:
	shared = self


func _ready() -> void:
	var n := 0
	for s: String in SURFS:
		var a: Array[AudioStream] = []
		for i in 30:
			var p := AUDIO + "steps/%s_%d.ogg" % [s, i]
			if not ResourceLoader.exists(p):
				break
			a.append(load(p))
		steps[s] = a
		n += a.size()
	for k: String in ["rain_light", "rain_heavy", "rain_roof", "rain_umbrella"]:
		var st := _wave(k)
		if st == null:
			continue
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(st as AudioStreamWAV).loop_end = (st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate
		var pl := AudioStreamPlayer.new()
		pl.stream = st
		pl.volume_db = -80.0
		add_child(pl)
		pl.play()
		loops[k] = pl
	for i in 12:                  # 발소리용 3D 소리 12개 돌려 씀
		var a3 := AudioStreamPlayer3D.new()
		a3.unit_size = 4.0
		a3.max_distance = 30.0
		add_child(a3)
		pool.append(a3)
	print("[asa] 소리: 발소리 %d, 비 고리 %d" % [n, loops.size()])
	if Pace10.shared:
		Pace10.shared.step.connect(_on_step)


func _wave(n: String) -> AudioStream:
	for ext: String in [".wav", ".ogg"]:
		var p := AUDIO + "fx/" + n + ext
		if ResourceLoader.exists(p):
			return load(p)
	return null


static func surface_of(name: String) -> String:
	var n := name.to_lower()
	for k in ["wood", "plank", "tatami"]:
		if k in n: return "wood"
	for k in ["gravel", "roji", "dirt", "leaves"]:
		if k in n: return "gravel"
	for k in ["grass", "moss", "forest", "t_ground"]:
		if k in n: return "grass"
	for k in ["metal", "steel", "grating", "paint"]:
		if k in n: return "metal"
	if "tile" in n: return "tile"
	return "concrete"


func _on_step(who: Node3D, pos: Vector3, surface: String, speed: float) -> void:
	var d := Director10.shared
	var is_player := who == Player10.shared
	var is_shiori := who is Figure10 and (who as Figure10).id == "shiori"
	if not is_player and not is_shiori:
		return
	if is_shiori and d and d.cur_era >= 2030:
		return                    # 2036: 그녀 발소리 없음(연출 D3)
	var s := surface_of(surface)
	var wet := d.rain if d else 0.0
	if wet > 0.3 and s == "concrete" and randf() < 0.35:
		s = "water"               # 비 오면 가끔 물 밟는 소리
	var a: Array = steps.get(s, [])
	if a.is_empty():
		a = steps.get("concrete", [])
	if a.is_empty():
		return
	var i := randi() % a.size()
	if a.size() > 1 and i == last_step:
		i = (i + 1) % a.size()
	last_step = i
	var sp := clampf(speed / 3.0, 0.4, 1.3)
	var vol := (0.3 if is_player else 0.3) * sp      # 발소리 약 5 dB 줄임(사용자 2026-12-13 "좀만 작게")
	var p := pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = a[i]
	p.global_position = pos
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = (1.16 if is_shiori else 1.0) * randf_range(0.94, 1.06)   # 시오리: 같은 묶음을 2.5반음 위로
	p.play()


const FX_ALIAS := {"shutter": "shutter_film"}


func play_fx(n: String, vol := 1.0, at = null) -> void:
	var st := _wave(FX_ALIAS.get(n, n))
	if st == null:
		return
	if at is Vector3:
		var p := pool[pool_i]
		pool_i = (pool_i + 1) % pool.size()
		p.stream = st
		p.global_position = at
		p.volume_db = linear_to_db(vol)
		p.pitch_scale = 1.0
		p.max_distance = 600.0
		p.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st
		p2.volume_db = linear_to_db(vol)
		add_child(p2)
		p2.finished.connect(p2.queue_free)
		p2.play()


func _set_vol(k: String, v: float) -> void:
	if loops.has(k):
		(loops[k] as AudioStreamPlayer).volume_db = linear_to_db(maxf(0.001, v))


var film_hooked: Node = null


## UI 스레드 FilmCamera 의 signal sound(name) → 효과음(fx/<이름>.wav|ogg, 없으면 조용히)
func _hook_film() -> void:
	var f := get_tree().get_first_node_in_group("film_camera")
	if f == null or f == film_hooked or not f.has_signal("sound"):
		return
	film_hooked = f
	f.connect("sound", func(n: StringName) -> void: play_fx("cam_" + String(n) if _wave("cam_" + String(n)) != null else String(n)))


func _process(dt: float) -> void:
	if film_hooked == null or not is_instance_valid(film_hooked):
		_hook_film()
	var d := Director10.shared
	var rain := (0.0 if d.mute else d.rain) if d else 0.0
	var pl := Player10.shared
	# 머리 위 지붕·처마면 빗소리를 낮춤 — 0.3초마다 위로 선 하나
	cover_t -= dt
	if cover_t <= 0.0 and pl:
		cover_t = 0.3
		var p := pl.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.UP * 15.0)
		q.exclude = [pl.get_rid()]
		cover = 0.0 if get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1.0
	var umb := pl != null and pl.hands != null and pl.hands.target == "umbrella"
	umb_a = U.interp(umb_a, 1.0 if (umb and cover < 0.5) else 0.0, dt, 3.0)
	cover_s = U.interp(cover_s, cover, dt, 2.0)
	var out := lerpf(1.0, 0.35, cover_s)
	var hv := smoothstep(0.35, 0.9, rain)
	_set_vol("rain_light", minf(rain * 2.0, 1.0) * (1.0 - 0.6 * hv) * out * 0.9)
	_set_vol("rain_heavy", hv * out)
	_set_vol("rain_roof", rain * cover_s * 0.8)
	_set_vol("rain_umbrella", rain * umb_a * 0.7)
