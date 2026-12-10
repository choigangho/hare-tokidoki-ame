class_name Sound10 extends Node3D
## 발소리·빗소리 — 언리얼 UAsaSound 옮김.
## 소리 파일: game10/data/audio/steps/<바닥>_<n>.ogg, fx/<이름>.wav (tools/godot10/sync.py 가 make_audio.py 로 만듦)
## + 저장소 안 효과음 assets/audio/{foley,sfx}/<이름>[_n].ogg|wav, 바탕 assets/audio/beds/, 목소리 assets/audio/voice/.
## 버스(default_bus_layout.tres): Ambient(비·바탕, 실내면 저역 통과) · SFX(발소리·효과음) · Voice(목소리) · Music.
##   SFX·Voice 는 방 울림(리버브) 하나씩 — 들어간 방(interiors_out.json rooms)의 바닥·쓰임으로 정함.
## 다른 스레드가 부르는 것: play_fx(이름, 볼륨, 자리), play_voice(이름, 자리, 볼륨, 고리) → 플레이어, set_bed(이름, 볼륨, 초)

static var shared: Sound10

const SURFS := ["concrete", "wood", "gravel", "grass", "metal", "water", "tile"]
const AUDIO := U.DATA + "audio/"
const FX_DIRS := [U.DATA + "audio/fx/", "res://assets/audio/foley/", "res://assets/audio/sfx/"]
const BUS_AMB := &"Ambient"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"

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
		pl.bus = BUS_AMB
		add_child(pl)
		pl.play()
		loops[k] = pl
	for i in 12:                  # 발소리용 3D 소리 12개 돌려 씀
		var a3 := AudioStreamPlayer3D.new()
		a3.unit_size = 4.0
		a3.max_distance = 30.0
		a3.bus = BUS_SFX
		add_child(a3)
		pool.append(a3)
	_load_rooms()
	print("[asa] 소리: 발소리 %d, 비 고리 %d, 방 %d" % [n, loops.size(), rooms.size()])
	if Pace10.shared:
		Pace10.shared.step.connect(_on_step)


var wave_cache := {}          # 이름 → Array[AudioStream] (없으면 빈 배열)
var wave_last := {}           # 이름 → 지난번 고른 번호(같은 것 두 번 연속 안 나게)


## 이름 하나 → 파일 여럿: <이름>.ogg|wav 또는 <이름>_0, _1 …(변형). 처음 찾은 폴더 것만.
func _waves(n: String) -> Array:
	if wave_cache.has(n):
		return wave_cache[n]
	var a: Array[AudioStream] = []
	for dir: String in FX_DIRS:
		for ext: String in [".ogg", ".wav"]:
			if ResourceLoader.exists(dir + n + ext):
				a.append(load(dir + n + ext))
		for i in 12:
			var got := false
			for ext: String in [".ogg", ".wav"]:
				if ResourceLoader.exists(dir + "%s_%d%s" % [n, i, ext]):
					a.append(load(dir + "%s_%d%s" % [n, i, ext]))
					got = true
			if not got:
				break
		if not a.is_empty():
			break
	wave_cache[n] = a
	return a


func _wave(n: String) -> AudioStream:
	var a := _waves(n)
	if a.is_empty():
		return null
	var i := randi() % a.size()
	if a.size() > 1 and i == int(wave_last.get(n, -1)):
		i = (i + 1) % a.size()
	wave_last[n] = i
	return a[i]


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
	if room_cur == "bunker" and is_player:
		var bk := _waves("step_bunker")   # 모래 낀 콘크리트(신발 끌림)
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
	var sp := clampf(speed / 3.0, 0.4, 1.3)
	var vol := (0.55 if is_player else 0.38) * sp
	var p := pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = a[i]
	p.max_distance = 30.0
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
		p.pitch_scale = randf_range(0.97, 1.03)
		p.max_distance = 600.0
		p.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st
		p2.volume_db = linear_to_db(vol)
		p2.pitch_scale = randf_range(0.97, 1.03)
		p2.bus = BUS_SFX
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
	var out := lerpf(1.0, 0.35, cover_s) * lerpf(1.0, 0.45, room_in)
	var hv := smoothstep(0.35, 0.9, rain)
	_set_vol("rain_light", minf(rain * 2.0, 1.0) * (1.0 - 0.6 * hv) * out * 0.9)
	_set_vol("rain_heavy", hv * out)
	_set_vol("rain_roof", rain * cover_s * 0.8)
	_set_vol("rain_umbrella", rain * umb_a * 0.7)
	_rooms_tick(dt)
	_beds_tick(dt)
	_hands_tick(dt)
	_doors_tick(dt)
	_wall_tick(dt)
	_bunker_tick(dt)


# ------------------------------------------------------------------ 방 울림(interiors_out.json rooms)
## 바닥 재질·쓰임 → [울림 크기, 젖음(wet), 감쇠]. 바깥은 울림 0.
const ROOM_KIND := {
	"outdoor": [0.0, 0.0, 0.5],
	"wood": [0.28, 0.10, 0.65],      # 마루방·가게
	"tatami": [0.18, 0.05, 0.85],    # 다다미 = 소리 먹음
	"school": [0.5, 0.20, 0.45],     # 교실·복도(리놀륨·콘크리트 벽)
	"conc": [0.55, 0.26, 0.35],      # 콘크리트 창고·계단실
	"tile": [0.7, 0.34, 0.2],        # 목욕탕·타일
	"bunker": [0.0, 0.0, 0.5],       # 방공호: 원본 녹음(흐느낌 원본 2번) 그대로 — 울림·바탕 안 더함(사용자 2026-12-11)
}
var rooms: Array = []         # [{rect:Rect2(설계 m), z0, z1, kind, name}]
var room_cur := "outdoor"
var room_name := ""
var room_in := 0.0            # 0 바깥 … 1 실내(비 볼륨·저역 통과)
var room_wet := 0.0
var room_size := 0.0
var room_t := 0.0


func _load_rooms() -> void:
	var ij = U.json(U.DATA + "interiors_out.json")
	if not ij is Dictionary:
		return
	for r: Dictionary in ij.get("rooms", []):
		var rc: Array = r.get("rect", [])
		if rc.size() < 4:
			continue
		var fl := String(r.get("floor", ""))
		var bld := String(r.get("bld", ""))
		var nm := String(r.get("name", ""))
		var kind := "wood"
		if bld == "underground" or "防空壕" in nm: kind = "bunker"
		elif "tatami" in fl: kind = "tatami"
		elif "school" in fl: kind = "school"
		elif "tile" in fl or "terrazzo" in fl or "浴" in nm: kind = "tile"
		elif "conc" in fl or "dark" in fl: kind = "conc"
		var x0 := minf(float(rc[0]), float(rc[2]))
		var y0 := minf(float(rc[1]), float(rc[3]))
		var z := float(r.get("z", 0.0))
		rooms.append({"rect": Rect2(x0, y0, absf(float(rc[2]) - float(rc[0])), absf(float(rc[3]) - float(rc[1]))),
			"z0": z - 0.3, "z1": z + 3.0, "kind": kind, "name": nm})


## 지금 서 있는 방(설계 m: Godot (x, z, −y) 거꾸로). 겹치면 바닥이 가장 높은(=발 바로 밑) 방.
func room_at(p: Vector3) -> Dictionary:
	var q := Vector2(p.x, -p.z)
	var best := {}
	for r: Dictionary in rooms:
		if p.y >= float(r["z0"]) and p.y <= float(r["z1"]) and (r["rect"] as Rect2).has_point(q):
			if best.is_empty() or float(r["z0"]) > float(best["z0"]):
				best = r
	return best


func _rooms_tick(dt: float) -> void:
	var pl := Player10.shared
	room_t -= dt
	if room_t <= 0.0 and pl:
		room_t = 0.25
		var r := room_at(pl.global_position)
		room_cur = String(r.get("kind", "outdoor"))
		room_name = String(r.get("name", ""))
	var k: Array = ROOM_KIND.get(room_cur, ROOM_KIND["outdoor"])
	var inside := 0.0 if room_cur == "outdoor" else 1.0
	room_in = U.interp(room_in, inside, dt, 2.5)
	room_wet = U.interp(room_wet, float(k[1]), dt, 2.5)
	room_size = U.interp(room_size, float(k[0]), dt, 2.5)
	for b: StringName in [BUS_SFX, BUS_VOICE]:
		var bi := AudioServer.get_bus_index(b)
		if bi < 0 or AudioServer.get_bus_effect_count(bi) < 1:
			continue
		var rv := AudioServer.get_bus_effect(bi, 0) as AudioEffectReverb
		if rv:
			rv.wet = room_wet
			rv.room_size = maxf(0.05, room_size)
			rv.damping = float(k[2])
	var ai := AudioServer.get_bus_index(BUS_AMB)
	if ai >= 0 and AudioServer.get_bus_effect_count(ai) >= 1:
		var lp := AudioServer.get_bus_effect(ai, 0) as AudioEffectLowPassFilter
		if lp:
			lp.cutoff_hz = lerpf(20000.0, 1400.0, room_in)   # 안에선 바깥 비가 벽 너머로 먹먹하게


# ------------------------------------------------------------------ 바탕 고리(assets/audio/beds/<이름>.ogg)
## 방 종류 → 저절로 트는 바탕(볼륨). 장면이 set_bed 로 덮어쓸 수 있음.
const ROOM_BED := {}          # 예: {"bunker": ["이름", 0.35]}
var beds := {}                # 이름 → {player, vol(지금), to(목표), spd}
var bed_forced := {}          # 이름 → 목표 볼륨(set_bed 로 정한 것, -1 = 저절로)


func _bed_player(n: String) -> Dictionary:
	if beds.has(n):
		return beds[n]
	var st: AudioStream = null
	for p: String in ["res://assets/audio/beds/%s.ogg" % n, AUDIO + "beds/%s.ogg" % n]:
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
	pl.bus = BUS_AMB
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


func _beds_tick(dt: float) -> void:
	var auto := {}
	if ROOM_BED.has(room_cur):
		var e: Array = ROOM_BED[room_cur]
		auto[String(e[0])] = float(e[1])
		_bed_player(String(e[0]))
	for n: String in beds:
		var b: Dictionary = beds[n]
		if b.is_empty():
			continue
		var to := float(bed_forced.get(n, auto.get(n, 0.0)))
		b["vol"] = U.approach(float(b["vol"]), to, dt, float(b["spd"]) if bed_forced.has(n) else 0.6)
		var pl := b["player"] as AudioStreamPlayer
		pl.volume_db = linear_to_db(maxf(0.0001, float(b["vol"])))
		if float(b["vol"]) > 0.001 and not pl.playing:
			pl.play()
		elif float(b["vol"]) <= 0.001 and pl.playing:
			pl.stop()


# ------------------------------------------------------------------ 목소리(Voice 버스)
## 목소리 파일: assets/audio/voice/<이름>.ogg|wav 또는 data/audio/voice/. at 이 Vector3 면 그 자리에서(3D).
## 돌려준 플레이어로 멈추거나 볼륨을 바꿈. 방공호 흐느낌처럼 바탕 위에 얹는 소리용.
func play_voice(n: String, at = null, vol := 1.0, loop := false) -> Node:
	var st: AudioStream = null
	for p: String in ["res://assets/audio/voice/%s.ogg" % n, "res://assets/audio/voice/%s.wav" % n,
			AUDIO + "voice/%s.ogg" % n, AUDIO + "voice/%s.wav" % n]:
		if ResourceLoader.exists(p):
			st = load(p)
			break
	if st == null:
		push_warning("[asa] 목소리 파일 없음: " + n)
		return null
	if loop:
		if st is AudioStreamOggVorbis: (st as AudioStreamOggVorbis).loop = true
		elif st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate)
	var node: Node
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = st
		p3.bus = BUS_VOICE
		p3.unit_size = 3.0
		p3.max_distance = 25.0
		p3.volume_db = linear_to_db(vol)
		add_child(p3)
		p3.global_position = at
		p3.play()
		node = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st
		p2.bus = BUS_VOICE
		p2.volume_db = linear_to_db(vol)
		add_child(p2)
		p2.play()
		node = p2
	if not loop:
		node.connect("finished", node.queue_free)
	return node


# ------------------------------------------------------------------ 손동작 소리(Hands10 을 지켜봄, 손 코드는 안 고침)
## 손동작 이름 → [[초, 소리 이름, 볼륨], …]. 초는 Hands10.ACTS 키 시간(손이 닿는 순간)에 맞춤.
const HAND_CUES := {
	"take": [[0.42, "grab_small", 0.8]],
	"place": [[0.52, "put_small", 0.8]],
	"reach": [[0.5, "touch_surface", 0.5]],
	"key_turn": [[0.3, "key_in", 0.7], [0.58, "key_turn", 0.8], [1.02, "key_turn", 0.6]],
	"open_box": [[0.42, "lid_open", 0.8]],
	"flip": [[0.25, "page_flip", 0.7]],
	"faucet": [[0.55, "tap_turn", 0.8]],
	"pour": [[0.65, "pour", 0.6]],
	"tank_invert": [[0.7, "tank_slosh", 0.6], [1.5, "tank_slosh", 0.6]],
	"clip_print": [[1.15, "clip_snap", 0.8]],
	"label": [[0.3, "tape_peel", 0.8], [0.85, "tape_press", 0.6]],
}
## 손 자세 바뀔 때(이전 → 새). "*" 는 아무거나.
const POSE_CUES := [
	["*", "umbrella", "umbrella_open", 0.9],
	["umbrella", "*", "umbrella_close", 0.8],
	["*", "notebook", "notebook_open", 0.6],
	["notebook", "*", "notebook_close", 0.6],
	["*", "bag_head", "bag_pick", 0.7],
	["*", "key", "keys_jingle", 0.6],
	["*", "lantern", "lantern_pick", 0.6],
]
var hand_act := ""
var hand_t := 0.0
var hand_fired := 0
var hand_pose := "none"


## 손은 귀 바로 앞 → 2D 로(가까운 소리는 3D 감쇠가 오히려 흐려짐)
func _hand_fx(n: String, vol: float) -> void:
	play_fx(n, vol)


func _hands_tick(dt: float) -> void:
	var pl := Player10.shared
	if pl == null or pl.hands == null:
		return
	var h := pl.hands
	if h.act_name != hand_act:
		hand_act = h.act_name
		hand_t = 0.0
		hand_fired = 0
	if hand_act != "" and HAND_CUES.has(hand_act):
		hand_t += dt
		var cues: Array = HAND_CUES[hand_act]
		while hand_fired < cues.size() and hand_t >= float(cues[hand_fired][0]):
			var c: Array = cues[hand_fired]
			_hand_fx(String(c[1]), float(c[2]))
			hand_fired += 1
	if h.cur != hand_pose:
		var was := hand_pose
		hand_pose = h.cur
		if "umbrella" in was and "umbrella" in hand_pose:
			return                # 우산 ↔ 어깨 걸침은 접지 않음
		for c: Array in POSE_CUES:
			if (c[0] == "*" or c[0] == was) and (c[1] == "*" or c[1] == hand_pose):
				_hand_fx(String(c[2]), float(c[3]))


# ------------------------------------------------------------------ 문(그룹 "doors" 의 Door10 을 지켜봄)
var door_prev := {}           # 문 → 지난 amount
var door_scan_t := 0.0


func _door_kind(d: Node) -> String:
	var t := String(d.get("tag")).to_lower()
	for k in ["metal", "iron", "steel", "shutter", "bunker", "gate", "hatch"]:
		if k in t: return "metal"
	for k in ["slide", "fusuma", "shoji", "glass", "kiri"]:
		if k in t: return "slide"
	return "wood"


func _doors_tick(dt: float) -> void:
	door_scan_t -= dt
	if door_scan_t > 0.0:
		return
	door_scan_t = 0.05
	var pl := Player10.shared
	if pl == null:
		return
	for d: Node in get_tree().get_nodes_in_group("doors"):
		var n3 := d as Node3D
		if n3 == null or n3.global_position.distance_to(pl.global_position) > 25.0:
			continue
		var a := float(d.get("amount"))
		var was := float(door_prev.get(d, a))
		door_prev[d] = a
		var at: Vector3 = d.call("center") if d.has_method("center") else n3.global_position
		var kind := _door_kind(d)
		if was <= 0.01 and a > 0.01:
			play_fx(kind + "_open", 0.8, at)
		elif was > 0.04 and a <= 0.04:
			play_fx(kind + "_close", 0.9, at)
		if bool(d.get("jammed")) and float(d.get("jam_t")) > 0.3 and not d.has_meta("snd_jam"):
			d.set_meta("snd_jam", true)
			play_fx("door_stuck", 0.9, at)


# ------------------------------------------------------------------ 벽 쓸림(벽에 붙어 걸으면 옷이 벽에 끌림)
## 어깨 높이에서 좌우로 짧은 선 2개. 벽이 RADIUS+7 cm 안이고 걷고 있으면 wall_rub 고리를 그 자리에서.
var rub: AudioStreamPlayer3D
var rub_vol := 0.0
var rub_t := 0.0
var rub_hit := false
var rub_at := Vector3.ZERO


func _wall_tick(dt: float) -> void:
	var pl := Player10.shared
	if pl == null:
		return
	if rub == null:
		var st := _wave("wall_rub")
		if st == null:
			return
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate)
		rub = AudioStreamPlayer3D.new()
		rub.stream = st
		rub.bus = BUS_SFX
		rub.unit_size = 2.0
		rub.volume_db = -80.0
		add_child(rub)
	rub_t -= dt
	if rub_t <= 0.0:
		rub_t = 0.08
		rub_hit = false
		var b := pl.global_transform.basis
		var o := pl.global_position + Vector3.UP * 1.3
		for side: float in [-1.0, 1.0]:
			var q := PhysicsRayQueryParameters3D.create(o, o + b.x * side * (Player10.RADIUS + 0.07))
			q.exclude = [pl.get_rid()]
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty():
				rub_hit = true
				rub_at = h["position"]
				break
	var sp := Vector2(pl.velocity.x, pl.velocity.z).length()
	var to := smoothstep(0.3, 1.6, sp) * 0.7 if rub_hit else 0.0
	rub_vol = U.approach(rub_vol, to, dt, 4.0)
	if rub_hit:
		rub.global_position = rub_at
	rub.volume_db = linear_to_db(maxf(0.0001, rub_vol))
	rub.pitch_scale = lerpf(0.9, 1.1, clampf(sp / 2.5, 0.0, 1.0))
	if rub_vol > 0.002 and not rub.playing:
		rub.play(randf() * 1.5)
	elif rub_vol <= 0.002 and rub.playing:
		rub.stop()


# ------------------------------------------------------------------ 방공호: 형광등·손전등·물방울
## 장면에서 부름: light_switch(자리, 켜짐?) — 켜짐이면 점등관 깜빡 → 웅 소리 고리, 아니면 깜빡이다 죽음.
## light_off(자리), light_flicker(자리), torch(켜기?, 헛딸깍?). 방공호 안에선 가끔 물방울(멀리서).
var light_lit := false
var light_at := Vector3.ZERO
var flick_t := 12.0
var drip_t := 6.0


func light_switch(at: Vector3, works := true) -> void:
	play_fx("fluo_switch", 0.8, at)
	light_at = at + Vector3.UP * 0.4
	if works:
		play_fx("fluo_start", 0.7, light_at)
		light_lit = true
		set_bed("fluo_hum", 0.35, 2.5)
	else:
		play_fx("fluo_fail", 0.7, light_at)


func light_off(at: Vector3) -> void:
	play_fx("fluo_switch", 0.8, at)
	if light_lit:
		play_fx("fluo_off", 0.6, light_at)
	light_lit = false
	set_bed("fluo_hum", 0.0, 0.15)


func light_flicker(at = null) -> void:
	play_fx("fluo_flicker", 0.6, at if at is Vector3 else light_at)


func torch(on := true, dead := false) -> void:
	play_fx("torch_dead" if dead else "torch_click", 0.7 if on else 0.55)


func _bunker_tick(dt: float) -> void:
	if light_lit:
		flick_t -= dt
		if flick_t <= 0.0:
			flick_t = randf_range(10.0, 30.0)
			if randf() < 0.4:
				light_flicker()
	if room_cur != "bunker":
		return
	drip_t -= dt
	if drip_t <= 0.0:
		drip_t = randf_range(4.0, 11.0)
		var pl := Player10.shared
		if pl:
			var a := randf() * TAU
			play_fx("drip", randf_range(0.25, 0.5), pl.global_position + Vector3(cos(a) * 3.0, 1.8, sin(a) * 3.0))
