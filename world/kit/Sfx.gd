class_name Sfx
extends RefCounted
## 효과음 한 번 내기(assets/audio/sfx/<이름>.wav, tools/style/bake_sfx.py 가 합성). 소리는 그 자리(3D)에서 남.

const DIR := "res://assets/audio/sfx/"
static var _cache := {}


static func stream(n: String) -> AudioStream:
	if not _cache.has(n):
		var p := DIR + n + ".wav"
		_cache[n] = load(p) if ResourceLoader.exists(p) else null
	return _cache[n]


## at 의 자리에서 n 을 냄. pitch_rand: 높낮이를 조금씩 바꿔 같은 소리 반복이 덜 거슬리게.
static func play(at: Node3D, n: String, db := 0.0, pitch_rand := 0.06, pos = null) -> AudioStreamPlayer3D:
	var s := stream(n)
	if s == null or at == null or not at.is_inside_tree(): return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = 1.0 + randf_range(-pitch_rand, pitch_rand)
	p.unit_size = 3.0
	p.max_distance = 30.0
	at.get_tree().current_scene.add_child(p)
	p.global_position = pos if pos != null else at.global_position
	p.finished.connect(p.queue_free)
	p.play()
	return p


## 계속 나는 소리(물): 멈출 때 stop_loop 로 끔
static func loop(at: Node3D, n: String, db := 0.0) -> AudioStreamPlayer3D:
	var s := stream(n)
	if s == null: return null
	if s is AudioStreamWAV:
		var w := (s as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / 2
		s = w
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = 2.5
	p.max_distance = 20.0
	at.add_child(p)
	p.play()
	return p
