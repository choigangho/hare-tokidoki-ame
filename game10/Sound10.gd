class_name Sound10 extends Node3D
## 소리 총괄(파사드). 실제 일은 game10/sound/ 의 부품이 하고, 숫자·파일 찾는 곳·버스는 game10/sound/events.json 표에 있음.
## 소리 파일: game10/data/audio/steps/<바닥>_<n>.ogg, fx/<이름>.wav + 저장소 안 assets/audio/{foley,sfx}/<이름>[_n].ogg|wav, 바탕 assets/audio/beds/, 목소리 assets/audio/voice/.
## 버스(default_bus_layout.tres): Ambient(비·바탕, 실내면 저역 통과) · SFX(발소리·효과음) · Voice(목소리) · Music. SFX·Voice 는 방 울림.
## 부품: SoundRooms10(방 울림) · SoundSteps10(발소리) · SoundRain10(비) · SoundBeds10(바탕) · SoundHands10(손) · SoundDoors10(문) · SoundWallRub10(벽 쓸림) · SoundBunker10(형광등·손전등·물방울)
## 다른 스레드가 부르는 것(그대로): play_fx(이름, 볼륨, 자리), play_voice(이름, 자리, 볼륨, 고리) → 플레이어, set_bed(이름, 볼륨, 초),
##   light_switch(자리, 켜짐?)·light_off(자리)·light_flicker(자리)·torch(켜기?, 헛딸깍?), room_at(p) 와 room_cur·room_name·room_in
## 새 이름: play_event(이름, 자리) — 크기는 표 events 구역(없으면 0 dB), play_db(이름, dB, 자리)

static var shared: Sound10

const AUDIO := U.DATA + "audio/"
const BUS_AMB := &"Ambient"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"

var pool: Array[AudioStreamPlayer3D] = []
var pool_i := 0
var count_steps := 0
var count_rooms := 0
# 방 상태(SoundRooms10 이 갱신, 다른 부품이 읽음)
var room_cur := "outdoor"
var room_name := ""
var room_in := 0.0            # 0 바깥 … 1 실내(비 볼륨·저역 통과)

var rooms_p: SoundRooms10
var steps_p: SoundSteps10
var rain_p: SoundRain10
var beds_p: SoundBeds10
var hands_p: SoundHands10
var doors_p: SoundDoors10
var rub_p: SoundWallRub10
var bunker_p: SoundBunker10
var parts: Array[SoundPart10] = []
var film_hooked: Node = null


func _init() -> void:
	shared = self


func _add(p: SoundPart10, nm: String) -> SoundPart10:
	p.name = nm
	p.snd = self
	add_child(p)
	parts.append(p)
	return p


func _ready() -> void:
	var pc := SoundTable10.sec("pool")
	for i in int(SoundTable10.f(pc, "size", 12.0)):      # 발소리·효과음용 3D 소리 돌려 씀
		var a3 := AudioStreamPlayer3D.new()
		a3.unit_size = SoundTable10.f(pc, "unit_size", 4.0)
		a3.max_distance = 30.0
		a3.bus = SoundTable10.bus("sfx")
		add_child(a3)
		pool.append(a3)
	# 방 울림이 먼저 돌아야(room_cur) 나머지가 맞음
	rooms_p = _add(SoundRooms10.new(), "Rooms") as SoundRooms10
	steps_p = _add(SoundSteps10.new(), "Steps") as SoundSteps10
	rain_p = _add(SoundRain10.new(), "Rain") as SoundRain10
	beds_p = _add(SoundBeds10.new(), "Beds") as SoundBeds10
	hands_p = _add(SoundHands10.new(), "Hands") as SoundHands10
	doors_p = _add(SoundDoors10.new(), "Doors") as SoundDoors10
	rub_p = _add(SoundWallRub10.new(), "WallRub") as SoundWallRub10
	bunker_p = _add(SoundBunker10.new(), "Bunker") as SoundBunker10
	for p in parts:
		p.setup()
	print("[asa] 소리: 발소리 %d, 비 고리 %d, 방 %d" % [count_steps, rain_p.loops.size(), count_rooms])


func _process(dt: float) -> void:
	if film_hooked == null or not is_instance_valid(film_hooked):
		_hook_film()
	for p in parts:
		p.tick(dt)


# ------------------------------------------------------------------ 효과음
static func surface_of(name: String) -> String:
	var n := name.to_lower()
	for rule: Array in SoundTable10.sec("steps").get("keywords", []):
		for k: String in rule[1]:
			if k in n:
				return String(rule[0])
	return String(SoundTable10.sec("steps").get("default_surface", "concrete"))


func room_at(p: Vector3) -> Dictionary:
	return rooms_p.room_at(p)


## 3D 소리 풀에서 하나 꺼내 재생(발소리·효과음)
func play_3d(st: AudioStream, at: Vector3, db: float, pitch: float, max_dist: float) -> void:
	var p := pool[pool_i]
	pool_i = (pool_i + 1) % pool.size()
	p.stream = st
	p.global_position = at
	p.volume_db = db
	p.pitch_scale = pitch
	p.max_distance = max_dist
	p.play()


## 이름 → 효과음. db 는 표 events[이름].db 에 더함. at 이 Vector3 면 그 자리에서(3D), 아니면 2D.
func play_db(n: String, db := 0.0, at = null) -> void:
	n = SoundTable10.alias(n)
	var st := SoundLib10.pick(n)
	if st == null:
		return
	var df := SoundTable10.sec("fx_default")
	var ev: Dictionary = SoundTable10.sec("events").get(n, {})
	var g := db + SoundTable10.f(ev, "db")
	var jit := SoundTable10.f(ev, "pitch_jitter", SoundTable10.f(df, "pitch_jitter", 0.03))
	var pitch := randf_range(1.0 - jit, 1.0 + jit)
	if at is Vector3:
		play_3d(st, at, g, pitch, SoundTable10.f(ev, "max_distance", SoundTable10.f(df, "max_distance", 600.0)))
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st
		p2.volume_db = g
		p2.pitch_scale = pitch
		p2.bus = SoundTable10.bus(String(ev.get("bus", df.get("bus", "sfx"))))
		add_child(p2)
		p2.finished.connect(p2.queue_free)
		p2.play()


## 옛 호출 방식(선형 볼륨)
func play_fx(n: String, vol := 1.0, at = null) -> void:
	play_db(n, linear_to_db(vol), at)


## 표만 믿고 부르기
func play_event(n: String, at = null) -> void:
	play_db(n, 0.0, at)


## UI 스레드 FilmCamera 의 signal sound(name) → 효과음(fx/<이름>.wav|ogg, 없으면 조용히)
func _hook_film() -> void:
	var f := get_tree().get_first_node_in_group("film_camera")
	if f == null or f == film_hooked or not f.has_signal("sound"):
		return
	film_hooked = f
	f.connect("sound", func(n: StringName) -> void: play_fx("cam_" + String(n) if SoundLib10.pick("cam_" + String(n)) != null else String(n)))


# ------------------------------------------------------------------ 바탕·목소리·방공호(부품에 넘김)
func set_bed(n: String, vol: float, sec := 2.0) -> void:
	beds_p.set_bed(n, vol, sec)


func light_switch(at: Vector3, works := true) -> void:
	bunker_p.light_switch(at, works)


func light_off(at: Vector3) -> void:
	bunker_p.light_off(at)


func light_flicker(at = null) -> void:
	bunker_p.light_flicker(at)


func torch(on := true, dead := false) -> void:
	bunker_p.torch(on, dead)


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
		SoundLib10.make_loop(st)
	var vc := SoundTable10.sec("voice")
	var node: Node
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = st
		p3.bus = SoundTable10.bus("voice")
		p3.unit_size = SoundTable10.f(vc, "unit_size", 3.0)
		p3.max_distance = SoundTable10.f(vc, "max_distance", 25.0)
		p3.volume_db = linear_to_db(vol)
		add_child(p3)
		p3.global_position = at
		p3.play()
		node = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = st
		p2.bus = SoundTable10.bus("voice")
		p2.volume_db = linear_to_db(vol)
		add_child(p2)
		p2.play()
		node = p2
	if not loop:
		node.connect("finished", node.queue_free)
	return node
