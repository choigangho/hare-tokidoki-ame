class_name Sound10 extends Node3D
## 발소리·빗소리 — 언리얼 UAsaSound 옮김.
## 소리 파일: modules/story/data/audio/steps/<바닥>_<n>.ogg, fx/<이름>.wav (tools/godot10/sync.py 가 make_audio.py 로 만듦)
## 2026-12-13: 새 발소리·바탕(참새·바람·비)은 assets/audio/town10/ 을 먼저 씀(tools/sound/make_town10.py, git 에 있음 → 맥은 Pull 만).

static var shared: Sound10

const SURFS := ["concrete", "wood", "gravel", "grass", "metal", "water", "tile"]
const AUDIO := U.DATA + "audio/"
const TOWN := "res://assets/audio/town10/"
const BEDS := ["air", "birds", "sparrows", "wind"]   # 늘 도는 바탕(크기만 바꿈)

var steps := {}               # 바닥 → Array[AudioStream]
var last_step := -1
var loops := {}               # 이름 → AudioStreamPlayer
var cover := 0.0
var cover_s := 0.0
var cover_t := 0.0
var umb_a := 0.0
var pool: Array[AudioStreamPlayer3D] = []
var pool_i := 0
var wet_steps: Array[AudioStream] = []   # 비 올 때 발소리에 얹는 물기
var t_all := 0.0
var spar_a := 0.0             # 참새 무리: 가끔 왔다 감
var spar_t := 8.0
var spar_on := false


func _init() -> void:
	shared = self


func _ready() -> void:
	var n := 0
	for s: String in SURFS:
		var a: Array[AudioStream] = _list(TOWN + "steps/" + s + "_%d.ogg")
		if a.is_empty():
			a = _list(AUDIO + "steps/" + s + "_%d.ogg")   # 옛 발소리(맥 data)
		steps[s] = a
		n += a.size()
	wet_steps = _list(TOWN + "steps/wet_%d.ogg")
	for k: String in ["rain_light", "rain_heavy", "rain_roof", "rain_umbrella"] + BEDS:
		var st := _bed(k)
		if st == null:
			continue
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		elif st is AudioStreamWAV:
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
	print("[asa] 소리: 발소리 %d(+물기 %d), 바탕 고리 %d" % [n, wet_steps.size(), loops.size()])
	if Pace10.shared:
		Pace10.shared.step.connect(_on_step)


func _list(pat: String) -> Array[AudioStream]:
	var a: Array[AudioStream] = []
	for i in 80:
		var p := pat % i
		if not ResourceLoader.exists(p):
			break
		a.append(load(p))
	return a


## 바탕 고리: 새 것(assets/audio/town10/beds) 먼저, 없으면 옛 data/audio/fx
func _bed(n: String) -> AudioStream:
	var p := TOWN + "beds/" + n + ".ogg"
	if ResourceLoader.exists(p):
		return load(p)
	return _wave(n)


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
	if wet > 0.3 and s == "concrete" and randf() < 0.1 + 0.1 * wet:
		s = "water"               # 비 오면 가끔 웅덩이를 밟음(예전 35% → 덜 자주)
	var hard := s == "concrete" or s == "tile" or s == "metal" or s == "wood"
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
	var vol := (0.34 if is_player else 0.3) * sp * randf_range(0.88, 1.0)   # 새 발소리(봉우리 −3 dBFS)는 옛것보다 작게 만들어져 있음
	var p := pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = a[i]
	p.global_position = pos
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = (1.16 if is_shiori else 1.0) * randf_range(0.95, 1.05)   # 시오리: 같은 묶음을 2.5반음 위로
	p.play()
	if wet > 0.3 and hard and not wet_steps.is_empty():   # 젖은 바닥: 발밑 물기 얇게 얹음
		var w := pool[pool_i]
		pool_i = (pool_i + 1) % pool.size()
		w.stream = wet_steps[randi() % wet_steps.size()]
		w.global_position = pos
		w.volume_db = linear_to_db(vol * 0.8 * clampf(wet, 0.0, 1.0))
		w.pitch_scale = randf_range(0.92, 1.08)
		w.play()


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
	_beds(dt, rain, d)


## 늘 도는 바탕: 바깥 공기(air) · 새(birds, 맑을 때·낮) · 참새 무리(가끔) · 바람(천천히 일렁임)
func _beds(dt: float, rain: float, d: Director10) -> void:
	t_all += dt
	var night := 0.0
	if d and d.sky_cur.has("night"):
		night = float(d.sky_cur["night"])
	var quiet := 0.0 if (d and d.mute) else 1.0
	var inside := lerpf(1.0, 0.45, cover_s)          # 지붕 밑·안이면 바깥 소리 줄임
	var clear := clampf(1.0 - rain * 2.5, 0.0, 1.0)   # 비 오면 새는 숨음
	var day := 1.0 - night
	# 참새: 20~45초마다 무리가 와서 8~14초 지저귀다 감
	spar_t -= dt
	if spar_t <= 0.0:
		spar_on = not spar_on
		spar_t = randf_range(8.0, 14.0) if spar_on else randf_range(20.0, 45.0)
	spar_a = U.interp(spar_a, 1.0 if spar_on else 0.0, dt, 0.8)
	var gust := 0.5 + 0.3 * sin(t_all * 0.13) + 0.2 * sin(t_all * 0.31 + 1.7)   # 바람 일렁임(0~1)
	_set_vol("air", 0.22 * quiet * inside)
	_set_vol("birds", 0.16 * clear * day * quiet * inside)
	_set_vol("sparrows", 0.22 * spar_a * clear * day * quiet * inside)
	_set_vol("wind", (0.05 + 0.10 * gust + 0.12 * rain) * quiet * lerpf(1.0, 0.6, cover_s))
