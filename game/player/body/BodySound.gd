class_name HareBodySound extends Node3D
## 몸이 내는 소리. 발소리는 있던 녹음을 쓰고, 쓸리는 소리와 숨은 만들어 쓴다.
const FOLDER := "res://assets/audio/town10/steps/"
const FEET := {"concrete":["concrete",14],"stone":["concrete",14],"moss":["wet",16],"dirt":["gravel",10],"leaves":["grass",30],
		"wood":["wood",12],"metal":["metal",40],"plaster":["concrete",14],"water":["water",16]}
var cache := {}
var voices: Array[AudioStreamPlayer3D] = []
var turn := 0
var scrape: AudioStreamPlayer3D
var breath: AudioStreamPlayer
var scrape_goal := 0.
var tired := 0.
var breath_clock := 0.
var dice := RandomNumberGenerator.new()

func _ready() -> void:
	dice.seed = 4
	for i in range(8):
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 4.
		add_child(voice)
		voices.append(voice)
	scrape = AudioStreamPlayer3D.new()
	scrape.stream = rustle(2.,.16,true)
	scrape.volume_db = -60.
	add_child(scrape)
	scrape.play()
	breath = AudioStreamPlayer.new()
	breath.stream = rustle(.75,.07,false)
	add_child(breath)

## 거친 바람 소리 한 토막. soft 가 작을수록 낮고 부드럽다.
func rustle(seconds: float,soft: float,loop: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := int(seconds*rate)
	var raw := PackedFloat32Array()
	var low := 0.
	var slow := 0.
	for i in range(count):
		low = lerpf(low,dice.randf_range(-1,1),soft)
		slow = lerpf(slow,low,.02)
		raw.append(low-slow)
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	for i in range(count):
		var t := i/float(count)
		var value := raw[i]
		if loop:
			# 끝을 처음에 겹쳐 이어 붙은 티를 없앤다.
			var blend := clampf((t-.8)/.2,0.,1.)
			value = value*sqrt(1.-blend)+raw[int((t-.8)*count) if t>.8 else 0]*sqrt(blend)
		else:
			value *= pow(sin(PI*pow(t,.7)),1.6)
		bytes.encode_s16(i*2,int(clampf(value*2.4,-1.,1.)*32000))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = bytes
	if loop:
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = count
	return sound

func clip(path: String) -> AudioStream:
	if not cache.has(path):
		cache[path] = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
	return cache[path]

func play(path: String,loud: float,pitch: float) -> void:
	var sound := clip(path)
	if not sound:
		return
	turn = (turn+1)%voices.size()
	var voice := voices[turn]
	voice.stream = sound
	voice.volume_db = linear_to_db(clampf(loud,.001,2.))
	voice.pitch_scale = pitch*dice.randf_range(.94,1.06)
	voice.play()

func step(kind: String,loud: float) -> void:
	var set_of: Array = FEET.get(kind,FEET.concrete)
	play(FOLDER+"%s_%d.ogg"%[set_of[0],dice.randi()%int(set_of[1])],loud,1.)

## 몸통이 부딪히는 둔한 소리
func thud(kind: String,loud: float) -> void:
	play("res://assets/audio/sfx/bag_drop.ogg",loud,.72)
	var set_of: Array = FEET.get(kind,FEET.concrete)
	play(FOLDER+"%s_%d.ogg"%[set_of[0],dice.randi()%int(set_of[1])],loud*.8,.62)

func splash(loud: float) -> void:
	for i in range(3 if loud>.7 else 1):
		play(FOLDER+"water_%d.ogg"%(dice.randi()%28),loud,.6+i*.16)

func tick(dt: float,effort: float) -> void:
	scrape.volume_db = lerpf(scrape.volume_db,linear_to_db(maxf(scrape_goal,.001)),1.-exp(-12.*dt))
	scrape.pitch_scale = .7+scrape_goal*.7
	tired = move_toward(tired,effort,dt*(.09 if effort>tired else .06))
	if tired<.25:
		return
	breath_clock -= dt
	if breath_clock<=0.:
		breath_clock = lerpf(1.25,.5,tired)
		breath.pitch_scale = (1.25 if turn%2 else .95)*dice.randf_range(.95,1.05)
		turn += 1
		breath.volume_db = lerpf(-30.,-13.,tired)
		breath.play()
