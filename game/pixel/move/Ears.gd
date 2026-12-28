extends Node
## 소리. sound/ 의 임시 효과음(tools/pixel/move_sound.py)과 있던 발소리·옷 소리 녹음을 쓴다.
const MORE := {"step":"res://assets/audio/story/step_concrete_%d.ogg","cloth":"res://assets/audio/story/cloth_%d.ogg","creak":"res://assets/audio/story/creak_%d.ogg","slide":"res://assets/audio/story/door_slide_%d.ogg","meow":"res://assets/audio/animals/meow_%d.ogg"}
var pool := {}
var loops := {}
var n := 0

func fetch(path: String) -> AudioStream:
	if not pool.has(path):
		var real := ProjectSettings.globalize_path(path)
		pool[path] = load(path) if ResourceLoader.exists(path) else (null if not FileAccess.file_exists(real) else (AudioStreamOggVorbis.load_from_file(real) if path.ends_with("ogg") else AudioStreamWAV.load_from_file(real)))
	return pool[path]

func play(name: String,at := Vector3.INF,db := 0.,pitch := 1.) -> void:
	n += 1
	var s := fetch(MORE[name]%(n%(2 if name in ["slide","meow"] else 8)) if MORE.has(name) else "res://pixel/move/sound/%s.wav"%name)
	if not s: return
	var p: Node
	if at==Vector3.INF: p = AudioStreamPlayer.new()
	else: p = AudioStreamPlayer3D.new(); p.unit_size = 9.; p.position = at
	p.stream = s; p.volume_db = db; p.pitch_scale = pitch
	add_child(p); p.play(); p.finished.connect(p.queue_free)

func hum(name: String,db: float,pitch: float) -> void:
	if not loops.has(name):
		var p := AudioStreamPlayer.new(); var s: AudioStreamWAV = fetch("res://pixel/move/sound/%s.wav"%name)
		if not s: return
		s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length()*s.mix_rate)
		p.stream = s; add_child(p); p.play(); loops[name] = p
	loops[name].volume_db = db; loops[name].pitch_scale = maxf(.05,pitch)
