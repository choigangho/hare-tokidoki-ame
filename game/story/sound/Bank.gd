class_name HareStoryBank extends RefCounted
## 새 게임의 소리 창고. 파일은 모두 같은 크기로 다듬어 두었으니 크기는 이 표의 dB 하나로 정한다.
## 목록과 쓰는 자리는 docs/work/STORY_SOUND.md.
const HERE := "res://assets/audio/story/"
## 이름 → [벌 수(0 이면 한 개뿐), 기준 dB]
const SETS := {
	"step_concrete":[10,0.],"step_wood":[10,-1.],"step_dirt":[10,-3.],"step_metal":[10,-3.],"step_water":[12,-1.],"step_leaves":[12,-1.],
	"step_soft":[10,2.],"step_mat":[10,1.],
	"cloth":[12,-8.],"cloth_soft":[8,-9.],"fall":[5,2.],"wade":[9,-2.],"plunge":[3,2.],"rub_leaves":[0,-3.],"rub_hard":[0,-5.],
	"breath_in":[5,-8.],"breath_out":[6,-7.],
	"dig_in":[8,2.],"dig_lift":[5,-1.],"dig_hand":[9,-2.],"soil_fall":[5,0.],"crumbs":[4,-6.],"pat":[0,-3.],
	"tile":[9,-4.],"tile_lift":[5,-3.],"tile_break":[0,0.],"wood_knock":[7,-1.],"wood_crack":[6,1.],"creak":[9,-8.],"strain":[3,-5.],
	"door_slide":[2,-3.],"door_stuck":[2,-2.],"drip":[8,-14.],"ball":[10,-9.],
	"trunk":[2,-6.],"slump":[0,2.],"ice":[0,1.],"knife":[8,-6.],"basin":[0,-10.],"basin_drain":[0,-9.],"sparkler":[0,-12.],"tambourine":[8,-9.],"alarm":[0,-6.],
	"laugh":[4,-6.],"laugh_tape":[0,-7.],"papa_tape":[0,-4.],"pipe_laugh":[0,-8.],"pipe_papa":[0,-8.],"breath_near":[3,-9.],
	"knock_trunk":[0,2.],"knock_soil":[0,3.],"knock_bed":[0,2.],"knock_lid":[0,6.],"breath_dead":[0,1.],"roll_body":[0,5.],"soil_pour":[0,7.],"ball_burst":[0,6.],"run_behind":[0,5.],
	"bed_pool":[0,-9.],"bed_sea":[0,-12.],"bed_karaoke":[0,-6.],"bed_pipe":[0,-14.],
	"bed_woods":[0,-17.],"bed_room":[0,-28.],"bed_office":[0,-20.],"bed_lobby":[0,-20.],"bed_vend":[0,-12.],"bed_deep":[0,-27.],"bed_feast":[0,-20.]}
static var shelf := {}
static var last := {}
static var ready_buses := false

## 이름만 부르면 벌 가운데 하나를 골라 준다. 바로 앞에 낸 것은 다시 고르지 않는다.
static func pick(name_: String) -> AudioStream:
	var count := int(SETS[name_][0])
	if count==0:
		return clip(HERE+name_+".ogg")
	var which := randi()%count
	if which==int(last.get(name_,-1)):
		which = (which+1+randi()%(count-1))%count
	last[name_] = which
	return clip("%s%s_%d.ogg"%[HERE,name_,which])

static func clip(path: String) -> AudioStream:
	if not shelf.has(path):
		var full := ProjectSettings.globalize_path(path)
		shelf[path] = AudioStreamOggVorbis.load_from_file(full) if path.ends_with("ogg") else AudioStreamWAV.load_from_file(full)
	return shelf[path]

## 되풀이해 틀 바탕 소리
static func bed(name_: String) -> AudioStream:
	var stream := clip(HERE+name_+".ogg") as AudioStreamOggVorbis
	stream.loop = true
	return stream

static func gain(name_: String) -> float:
	return float(SETS[name_][1])

## 한 번 내고 스스로 사라진다. at 을 주면 그 자리에서 들린다. db 는 표의 기준에서 더하고 뺀다.
static func play(from: Node,name_: String,db := 0.,at := Vector3.INF,pitch := 1.) -> Node:
	open_buses()
	var voice: Node = AudioStreamPlayer3D.new() if at.is_finite() else AudioStreamPlayer.new()
	voice.set("stream",pick(name_))
	voice.set("volume_db",gain(name_)+db)
	# 하나뿐인 소리는 늘 똑같이 난다.
	voice.set("pitch_scale",pitch*(randf_range(.97,1.03) if int(SETS[name_][0])>0 else 1.))
	voice.set("bus",&"StoryBody")
	from.add_child(voice)
	if at.is_finite():
		(voice as AudioStreamPlayer3D).global_position = at
		voice.set("unit_size",3.)
		voice.set("max_db",0.)
	voice.connect("finished",voice.queue_free)
	voice.call("play")
	return voice

## 한 자리에서 줄곧 나는 소리(자판기, 멀리 들리는 잔치). unit 이 클수록 멀리까지 간다.
static func loop(from: Node,name_: String,at: Vector3,db := 0.,unit := 2.) -> AudioStreamPlayer3D:
	open_buses()
	var voice := AudioStreamPlayer3D.new()
	voice.stream = bed(name_)
	voice.volume_db = gain(name_)+db
	voice.unit_size = unit
	voice.max_db = gain(name_)+db
	voice.bus = &"StoryAir"
	var begin := func() -> void:
		voice.global_position = at
		voice.play(randf()*voice.stream.get_length())
	# 뒤에서 미리 짓는 장면은 아직 나무에 없으니 들어온 뒤에 튼다.
	if from.is_inside_tree():
		from.add_child(voice)
		begin.call()
	else:
		voice.ready.connect(begin,CONNECT_ONE_SHOT)
		from.add_child(voice)
	return voice

## StoryBody 는 방 크기만큼 울리고, StoryAir 는 바탕 소리다. 마지막에 찢어지지 않게만 막는다.
static func open_buses() -> void:
	if ready_buses:
		return
	ready_buses = true
	for title: String in ["StoryBody","StoryAir"]:
		AudioServer.add_bus()
		var at := AudioServer.bus_count-1
		AudioServer.set_bus_name(at,title)
		AudioServer.set_bus_send(at,&"Master")
	var room := AudioEffectReverb.new()
	room.wet = 0.
	room.dry = 1.
	room.predelay_msec = 12.
	room.hipass = .2
	AudioServer.add_bus_effect(AudioServer.get_bus_index("StoryBody"),room)
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -1.
	AudioServer.add_bus_effect(0,limit)

static func room_echo() -> AudioEffectReverb:
	open_buses()
	return AudioServer.get_bus_effect(AudioServer.get_bus_index("StoryBody"),0) as AudioEffectReverb
